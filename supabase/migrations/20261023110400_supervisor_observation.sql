-- The supervisor (« Le Patron ») in observation: the autonomy rules it follows and what it notices. In this step it only
-- proposes and warns; every rule starts at « proposal » (the seller decides), and the code ignores any other level until M7.

create table public.agent_policies (
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- The kind of action the rule governs: validate_order, follow_up_customer...
  action_type text not null check (char_length(btrim(action_type)) between 1 and 80),
  autonomy public.agent_autonomy not null default 'proposal',
  -- validate_order (S-01): largest order the agent may validate on its own, in dirhams.
  max_amount_dh numeric(10, 2) check (max_amount_dh >= 0),
  -- follow_up_customer (S-02): most follow-up messages per day.
  daily_limit smallint check (daily_limit >= 0),
  updated_at timestamptz not null default now(),
  primary key (shop_id, action_type)
);
comment on table public.agent_policies is 'Autonomy level of the supervisor for each kind of action, and its limits. The seller edits them; the API reads them.';
create trigger agent_policies_touch_updated_at before update on public.agent_policies for each row execute function app.touch_updated_at();

-- Decisions S-01 and S-02 of the platform core, everything at « proposal ».
create function app.create_agent_policies() returns trigger
language plpgsql set search_path = ''
as $$
begin
  insert into public.agent_policies (shop_id, action_type, autonomy, max_amount_dh, daily_limit) values
    (new.id, 'validate_order', 'proposal', 150, null),
    (new.id, 'follow_up_customer', 'proposal', null, 5)
  on conflict do nothing;
  return new;
end
$$;
create trigger shops_create_agent_policies after insert on public.shops for each row execute function app.create_agent_policies();

insert into public.agent_policies (shop_id, action_type, autonomy, max_amount_dh, daily_limit)
select s.id, p.action_type, 'proposal', p.max_amount_dh, p.daily_limit
from public.shops s
cross join (values ('validate_order', 150::numeric, null::smallint), ('follow_up_customer', null::numeric, 5::smallint)) as p (action_type, max_amount_dh, daily_limit)
on conflict do nothing;

create type public.finding_severity as enum ('info', 'warning', 'alert');
create type public.finding_status as enum ('open', 'resolved', 'dismissed');

create table public.agent_findings (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- order_risk: an order the supervisor does not trust; silent_conversation: a customer nobody answered.
  kind text not null check (kind in ('order_risk', 'silent_conversation')),
  severity public.finding_severity not null default 'warning',
  target_type text not null check (char_length(btrim(target_type)) between 1 and 40),
  target_id uuid not null,
  title text not null check (char_length(btrim(title)) between 1 and 200),
  -- The signals, shown as « Pourquoi ».
  why text[] not null default '{}' check (cardinality(why) <= 20),
  status public.finding_status not null default 'open',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id)
);
comment on table public.agent_findings is 'What the supervisor notices and warns about. The seller reads it; the API writes it.';
create index agent_findings_shop_status_idx on public.agent_findings (shop_id, status, created_at desc);
create index agent_findings_target_idx on public.agent_findings (target_type, target_id);
create trigger agent_findings_touch_updated_at before update on public.agent_findings for each row execute function app.touch_updated_at();

call app.secure_table('public.agent_policies', 'update', 'admins', array['autonomy', 'max_amount_dh', 'daily_limit']);
call app.secure_table('public.agent_findings', 'read', 'admins');

-- The supervisor's own calls (judging whether a conversation is tense) are one more kind of AI run.
alter table public.ai_runs drop constraint ai_runs_purpose_check;
alter table public.ai_runs add constraint ai_runs_purpose_check check (purpose in ('agent', 'transcription', 'embedding', 'translation', 'summary', 'supervisor'));
