-- Foundation: extensions, private helpers, and the tenancy tables (shops, members, profiles, settings).
--
-- Rules every migration follows (docs/05-database/database.md):
--   * every business table has `shop_id`, and row level security is enabled in the migration that creates it
--     (a call to app.secure_table at its end);
--   * a child row points to its parent with a composite key (parent_id, shop_id): a row can never reference another shop's data;
--   * the app (role `authenticated`) reads its shop's rows and edits configuration only, column by column; everything that has
--     an effect (send a message, validate an order, ask the AI) goes through the API (role `service_role`);
--   * `anon` has no access to anything, and a function created in `public` is closed until it is granted on purpose.

create extension if not exists vector with schema extensions;

-- ---------------------------------------------------------------------------------------------------------------------
-- Security: nothing in `public` is reachable by default.
-- ---------------------------------------------------------------------------------------------------------------------

-- Tables and sequences created by the migrations start closed to anon and authenticated.
alter default privileges for role postgres in schema public revoke all on tables from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
-- Functions are executable by PUBLIC unless that is revoked (a per-schema revoke from anon does not remove it): a function
-- created later in `public` is callable through /rest/v1/rpc only once it is granted on purpose.
alter default privileges for role postgres revoke execute on functions from public;
-- Functions of extensions (unaccent, pg_trgm...) stay usable.
alter default privileges for role postgres in schema extensions grant execute on functions to public;

-- The hosted project has `public.rls_auto_enable()` (event trigger helper, SECURITY DEFINER): not callable from the API.
do $$
begin
  if exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname = 'rls_auto_enable'
  ) then
    revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
  end if;
end
$$;

-- ---------------------------------------------------------------------------------------------------------------------
-- Private helpers (schema `app` is not exposed by the Data API).
-- ---------------------------------------------------------------------------------------------------------------------

create schema if not exists app;
comment on schema app is 'Private helpers for policies and triggers. Not exposed by the Data API.';
revoke all on schema app from public;
grant usage on schema app to authenticated, service_role;

create type public.member_role as enum ('owner', 'admin', 'agent');
comment on type public.member_role is 'owner and admin edit the configuration and see the figures; agent (later) reads and answers.';

create type public.ai_tone as enum ('mirror', 'warm', 'sober');
comment on type public.ai_tone is 'mirror: imitates the customer (default); warm: friendly; sober: short and neutral.';

create table public.shops (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 80),
  timezone text not null default 'Africa/Casablanca',
  -- Last order number given out (`#1048`); the next order takes the next one. Owned by the trigger, never written by the app.
  last_order_number integer not null default 1000 check (last_order_number >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.shops is 'One row per shop. The only tenant table without a shop_id column (its id is the shop id).';
comment on column public.shops.name is 'Shop name, editable in « Réglages de l’IA ». The only column the app may write.';
comment on column public.shops.timezone is 'Time zone of the shop (IANA name): « today », quiet hours and daily roll-ups follow it. Persisted timestamps are true UTC instants.';

create table public.shop_members (
  shop_id uuid not null references public.shops (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  -- The lowest role unless said otherwise: a code path that forgets the role never grants the highest one.
  role public.member_role not null default 'agent',
  created_at timestamptz not null default now(),
  primary key (shop_id, user_id)
);
comment on table public.shop_members is 'Which users belong to which shop. Written by the API only.';
create index shop_members_user_id_idx on public.shop_members (user_id);

-- The shops of the signed-in user, as an array (evaluated once per query: `shop_id = any ((select ...))` can use an index).
-- SECURITY DEFINER so a policy on shop_members itself cannot loop.
create function app.member_shop_ids() returns uuid[]
language sql stable security definer set search_path = ''
as $$
  select coalesce(array_agg(m.shop_id), '{}'::uuid[]) from public.shop_members m where m.user_id = (select auth.uid())
$$;

-- The shops whose configuration the signed-in user may edit and whose figures they may read.
create function app.admin_shop_ids() returns uuid[]
language sql stable security definer set search_path = ''
as $$
  select coalesce(array_agg(m.shop_id), '{}'::uuid[]) from public.shop_members m
  where m.user_id = (select auth.uid()) and m.role in ('owner', 'admin')
$$;

-- The same, one row per shop (storage policies compare folder names as text).
create function app.member_shops() returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select unnest(app.member_shop_ids())
$$;

create function app.admin_shops() returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select unnest(app.admin_shop_ids())
$$;

revoke all on function app.member_shop_ids() from public;
revoke all on function app.admin_shop_ids() from public;
revoke all on function app.member_shops() from public;
revoke all on function app.admin_shops() from public;
grant execute on function app.member_shop_ids() to authenticated, service_role;
grant execute on function app.admin_shop_ids() to authenticated, service_role;
grant execute on function app.member_shops() to authenticated, service_role;
grant execute on function app.admin_shops() to authenticated, service_role;

create function app.touch_updated_at() returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end
$$;

-- A row that is written once and never changed (history, logs). Deleting stays possible so a cascade can clean up.
create function app.forbid_update() returns trigger
language plpgsql set search_path = ''
as $$
begin
  raise exception '% is append-only: rows are never updated', tg_table_name using errcode = '55000';
end
$$;

create trigger shops_touch_updated_at before update on public.shops for each row execute function app.touch_updated_at();

-- Locks a business table (one with a `shop_id` column) the same way everywhere. `service_role` (the API) bypasses the
-- policies; `anon` gets nothing. A migration that creates a business table ends with a call to this procedure.
--   mode     'read'   members read their shop's rows;
--            'update' ... and owners and admins update them;
--            'edit'   ... and owners and admins also insert and delete them.
--   readers  'members' every member reads; 'admins' only owners and admins read (costs, figures).
--   columns  the only columns the app may write (insert and update); null = all of them. `shop_id` is always insertable.
create procedure app.secure_table(tbl regclass, mode text default 'read', readers text default 'members', columns text[] default null)
language plpgsql set search_path = ''
as $$
declare
  base text := (select c.relname from pg_catalog.pg_class c where c.oid = tbl);
  read_ids text := case readers when 'members' then 'app.member_shop_ids()' when 'admins' then 'app.admin_shop_ids()' end;
  cols text := (select string_agg(quote_ident(c), ', ') from unnest(columns) as c);
begin
  if read_ids is null or mode not in ('read', 'update', 'edit') then
    raise exception 'secure_table(%): unknown mode % or readers %', tbl, mode, readers;
  end if;
  execute format('alter table %s enable row level security', tbl);
  execute format('create policy %I on %s for select to authenticated using (shop_id = any ((select %s)::uuid[]))', base || '_select', tbl, read_ids);
  execute format('grant select on %s to authenticated', tbl);
  if mode in ('update', 'edit') then
    execute format(
      'create policy %I on %s for update to authenticated using (shop_id = any ((select app.admin_shop_ids())::uuid[])) with check (shop_id = any ((select app.admin_shop_ids())::uuid[]))',
      base || '_update', tbl
    );
    execute format('grant update %s on %s to authenticated', case when cols is null then '' else '(' || cols || ')' end, tbl);
  end if;
  if mode = 'edit' then
    execute format('create policy %I on %s for insert to authenticated with check (shop_id = any ((select app.admin_shop_ids())::uuid[]))', base || '_insert', tbl);
    execute format('create policy %I on %s for delete to authenticated using (shop_id = any ((select app.admin_shop_ids())::uuid[]))', base || '_delete', tbl);
    execute format('grant insert %s on %s to authenticated', case when cols is null then '' else '(shop_id, ' || cols || ')' end, tbl);
    execute format('grant delete on %s to authenticated', tbl);
  end if;
  execute format('grant all on %s to service_role', tbl);
end
$$;

revoke all on procedure app.secure_table(regclass, text, text, text[]) from public;

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 80),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.profiles is 'Display name of a user (« Bonsoir Salma »).';
create trigger profiles_touch_updated_at before update on public.profiles for each row execute function app.touch_updated_at();

create table public.shop_settings (
  shop_id uuid primary key references public.shops (id) on delete cascade,
  ai_tone public.ai_tone not null default 'mirror',
  use_emojis boolean not null default false,
  -- Global pause: the AI sends nothing while it is on.
  ai_paused boolean not null default false,
  -- « Ouverture du colis autorisée », added to the order summary.
  parcel_opening_allowed boolean not null default true,
  quiet_hours_enabled boolean not null default true,
  quiet_start time not null default '23:00',
  quiet_end time not null default '08:00',
  -- Minutes before the WhatsApp fallback when a notification is not seen.
  fallback_minutes smallint not null default 15 check (fallback_minutes between 1 and 240),
  notify_questions boolean not null default true,
  notify_orders boolean not null default true,
  notify_budget boolean not null default true,
  notify_evening_recap boolean not null default false,
  monthly_budget_dh numeric(10, 2) not null default 1500 check (monthly_budget_dh >= 0),
  budget_alert_percent smallint not null default 80 check (budget_alert_percent between 1 and 100),
  cost_per_order_goal_dh numeric(6, 2) not null default 2 check (cost_per_order_goal_dh >= 0),
  -- « Qualité et garantie »: the only source of the AI's answers about material and durability.
  quality_sheet text not null default '' check (char_length(quality_sheet) <= 1000),
  -- Exchange and return policy. The AI promises nothing about it: such requests go to a human.
  return_policy text not null default '' check (char_length(return_policy) <= 2000),
  updated_at timestamptz not null default now()
);
comment on table public.shop_settings is 'AI, quiet hours, notification and budget settings of a shop (one row, created with the shop).';
create trigger shop_settings_touch_updated_at before update on public.shop_settings for each row execute function app.touch_updated_at();

-- Every shop has its settings row from the start.
create function app.create_shop_settings() returns trigger
language plpgsql set search_path = ''
as $$
begin
  insert into public.shop_settings (shop_id) values (new.id);
  return new;
end
$$;

create trigger shops_create_settings after insert on public.shops for each row execute function app.create_shop_settings();

-- ---------------------------------------------------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------------------------------------------------

alter table public.shops enable row level security;
alter table public.shop_members enable row level security;
alter table public.profiles enable row level security;

create policy shops_select on public.shops for select to authenticated using (id = any ((select app.member_shop_ids())::uuid[]));
create policy shops_update on public.shops for update to authenticated
  using (id = any ((select app.admin_shop_ids())::uuid[])) with check (id = any ((select app.admin_shop_ids())::uuid[]));

create policy shop_members_select on public.shop_members for select to authenticated using (shop_id = any ((select app.member_shop_ids())::uuid[]));

create policy profiles_select on public.profiles for select to authenticated using (user_id = (select auth.uid()));
create policy profiles_update on public.profiles for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- The app renames the shop; the order counter, the time zone and the dates are the backend's.
grant select on public.shops to authenticated;
grant update (name) on public.shops to authenticated;
grant select on public.shop_members to authenticated;
grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;
grant all on public.shops, public.shop_members, public.profiles to service_role;

call app.secure_table('public.shop_settings', 'update');
