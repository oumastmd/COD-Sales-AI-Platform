-- M2 backend foundations: the WhatsApp channel of a shop, the raw webhooks, the event outbox, the log of agent actions,
-- and the version number of an order (optimistic lock). All written by the API; only agent_actions is read by the app.

create type public.event_actor as enum ('seller', 'sales_agent', 'supervisor', 'system', 'customer');
comment on type public.event_actor is 'Who caused an event: an agent must not react in a loop to its own actions.';

create type public.agent_kind as enum ('sales_agent', 'supervisor');
create type public.agent_autonomy as enum ('automatic', 'automatic_notify', 'proposal');
comment on type public.agent_autonomy is 'automatic: acts and logs; automatic_notify: acts, warns, time to undo; proposal: the seller approves. A forbidden action is never recorded.';
create type public.agent_action_state as enum ('proposed', 'executed', 'undone', 'rejected');

-- A table only the API touches: row level security on, no policy, so the app (authenticated) and anon see nothing.
create procedure app.lock_backend_table(tbl regclass)
language plpgsql set search_path = ''
as $$
begin
  execute format('alter table %s enable row level security', tbl);
  execute format('revoke all on %s from anon, authenticated', tbl);
  execute format('grant all on %s to service_role', tbl);
end
$$;
revoke all on procedure app.lock_backend_table(regclass) from public;

-- ---------------------------------------------------------------------------------------------------------------------
-- WhatsApp channel
-- ---------------------------------------------------------------------------------------------------------------------

create table public.whatsapp_channels (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- Identifier of the number at Meta (`metadata.phone_number_id` of every webhook): how a webhook finds its shop.
  phone_number_id text not null unique check (char_length(btrim(phone_number_id)) > 0),
  waba_id text check (char_length(btrim(waba_id)) > 0),
  -- The number as customers see it, E.164.
  display_phone text check (display_phone ~ '^\+[1-9][0-9]{7,14}$'),
  graph_version text not null default 'v23.0' check (graph_version ~ '^v[0-9]+\.[0-9]+$'),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id)
);
comment on table public.whatsapp_channels is 'The WhatsApp number of a shop. The access token stays in the API environment, never here.';
create index whatsapp_channels_shop_idx on public.whatsapp_channels (shop_id);
create trigger whatsapp_channels_touch_updated_at before update on public.whatsapp_channels for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------------------------------------------------
-- Raw webhooks
-- ---------------------------------------------------------------------------------------------------------------------

create table public.whatsapp_webhook_events (
  id uuid primary key default gen_random_uuid(),
  -- Null when the number is unknown (the webhook is kept, then ignored).
  shop_id uuid references public.shops (id) on delete cascade,
  received_at timestamptz not null default now(),
  signature_valid boolean not null,
  -- `messages`, `statuses`, ... (the field of the first change), for filtering.
  event_type text,
  payload jsonb not null,
  processed_at timestamptz,
  error text check (char_length(error) <= 2000)
);
comment on table public.whatsapp_webhook_events is 'Every webhook as Meta sent it, kept 30 days: to replay one and to check the real field names.';
create index whatsapp_webhook_events_received_idx on public.whatsapp_webhook_events (received_at);
create index whatsapp_webhook_events_shop_idx on public.whatsapp_webhook_events (shop_id) where shop_id is not null;
create index whatsapp_webhook_events_pending_idx on public.whatsapp_webhook_events (received_at) where processed_at is null;

-- ---------------------------------------------------------------------------------------------------------------------
-- Event outbox
-- ---------------------------------------------------------------------------------------------------------------------

create table public.domain_events (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- Order in which events were recorded (a bigint tie-breaker, like messages.seq).
  seq bigint generated always as identity,
  type text not null check (char_length(btrim(type)) between 1 and 80),
  actor public.event_actor not null,
  subject_type text not null check (char_length(btrim(subject_type)) between 1 and 40),
  subject_id uuid not null,
  payload jsonb not null default '{}' check (jsonb_typeof(payload) = 'object'),
  occurred_at timestamptz not null default now(),
  -- Set when the event has been handed to its subscribers.
  delivered_at timestamptz,
  unique (id, shop_id)
);
comment on table public.domain_events is 'Outbox: written in the same transaction as the change it describes, delivered afterwards, so an event is never lost.';
create index domain_events_pending_idx on public.domain_events (seq) where delivered_at is null;
create index domain_events_shop_idx on public.domain_events (shop_id, occurred_at desc);
create index domain_events_subject_idx on public.domain_events (subject_type, subject_id);

-- ---------------------------------------------------------------------------------------------------------------------
-- Log of agent actions
-- ---------------------------------------------------------------------------------------------------------------------

create table public.agent_actions (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  agent public.agent_kind not null,
  action_type text not null check (char_length(btrim(action_type)) between 1 and 80),
  target_type text not null check (char_length(btrim(target_type)) between 1 and 40),
  target_id uuid,
  -- The reasons shown to the seller (« Pourquoi cette action »).
  why text[] not null default '{}' check (cardinality(why) <= 20),
  autonomy public.agent_autonomy not null,
  state public.agent_action_state not null default 'proposed',
  -- The seller can undo until then (automatic_notify).
  undoable_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  constraint agent_actions_undoable_check check (undoable_until is null or state in ('executed', 'undone'))
);
comment on table public.agent_actions is 'What the agents did or proposed, why, and whether it was undone. The seller reads it; the API writes it.';
create index agent_actions_shop_created_idx on public.agent_actions (shop_id, created_at desc);
create index agent_actions_target_idx on public.agent_actions (target_type, target_id) where target_id is not null;
create trigger agent_actions_touch_updated_at before update on public.agent_actions for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------------------------------------------------
-- Optimistic lock on orders: every update bumps the version; a command updates `where version = <the one it read>`.
-- ---------------------------------------------------------------------------------------------------------------------

alter table public.orders add column version integer not null default 1 check (version > 0);
comment on column public.orders.version is 'Bumped by every update. A change made from an older version updates no row and is refused.';

create function app.bump_order_version() returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.version := old.version + 1;
  return new;
end
$$;
create trigger orders_bump_version before update on public.orders for each row execute function app.bump_order_version();

-- ---------------------------------------------------------------------------------------------------------------------
-- Access
-- ---------------------------------------------------------------------------------------------------------------------

call app.lock_backend_table('public.whatsapp_channels');
call app.lock_backend_table('public.whatsapp_webhook_events');
call app.lock_backend_table('public.domain_events');
call app.secure_table('public.agent_actions', 'read', 'admins');
