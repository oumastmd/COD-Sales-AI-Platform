-- What the AI does and what it costs: the log of its runs, the daily roll-up of costs and activity, the headline figures,
-- and the feed « Ce qui s’est passé ». All written by the backend; the app reads them.

create type public.activity_kind as enum (
  'order_awaiting_phone', 'ai_asked', 'order_to_validate', 'reply_blocked', 'photo_sent', 'seller_answered', 'seller_validated'
);

-- ---------------------------------------------------------------------------------------------------------------------
-- Journal of the AI
-- ---------------------------------------------------------------------------------------------------------------------

create table public.ai_runs (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  conversation_id uuid,
  -- The message the run produced, if one was sent.
  message_id uuid,
  -- What the call was for: the agent's reply, the transcription of a voice note, an embedding, a translation.
  purpose text not null default 'agent' check (purpose in ('agent', 'transcription', 'embedding', 'translation')),
  model text not null,
  input_tokens integer check (input_tokens >= 0),
  cached_input_tokens integer check (cached_input_tokens >= 0),
  output_tokens integer check (output_tokens >= 0),
  cost_dh numeric(12, 5) not null default 0 check (cost_dh >= 0),
  -- Tools called, in order: [{"name": "get_delivery_fee", "input": {...}, "output": {...}}].
  tools jsonb not null default '[]',
  -- Result of the pre-send check: passed, retried (second attempt passed), blocked (escalated), or not run.
  check_result text not null default 'not_run' check (check_result in ('passed', 'retried', 'blocked', 'not_run')),
  check_detail jsonb,
  duration_ms integer check (duration_ms >= 0),
  created_at timestamptz not null default now(),
  unique (id, shop_id),
  constraint ai_runs_tools_check check (jsonb_typeof(tools) = 'array'),
  constraint ai_runs_conversation_fk foreign key (conversation_id, shop_id) references public.conversations (id, shop_id) on delete set null (conversation_id),
  constraint ai_runs_message_fk foreign key (message_id, shop_id) references public.messages (id, shop_id) on delete set null (message_id)
);
comment on table public.ai_runs is 'One row per AI call: model, tokens, cost, tools used, result of the check. Feeds « Pourquoi cette réponse » and the costs.';
create index ai_runs_shop_created_idx on public.ai_runs (shop_id, created_at desc);
create index ai_runs_conversation_idx on public.ai_runs (conversation_id, shop_id) where conversation_id is not null;
create index ai_runs_message_idx on public.ai_runs (message_id, shop_id) where message_id is not null;
create trigger ai_runs_append_only before update on public.ai_runs for each row execute function app.forbid_update();

-- ---------------------------------------------------------------------------------------------------------------------
-- Roll-ups
-- ---------------------------------------------------------------------------------------------------------------------

create table public.daily_stats (
  shop_id uuid not null references public.shops (id) on delete cascade,
  day date not null,
  ai_cost_dh numeric(10, 2) not null default 0 check (ai_cost_dh >= 0),
  whatsapp_cost_dh numeric(10, 2) not null default 0 check (whatsapp_cost_dh >= 0),
  hosting_cost_dh numeric(10, 2) not null default 0 check (hosting_cost_dh >= 0),
  total_cost_dh numeric(10, 2) generated always as (ai_cost_dh + whatsapp_cost_dh + hosting_cost_dh) stored,
  conversations integer not null default 0 check (conversations >= 0),
  orders integer not null default 0 check (orders >= 0),
  -- Share of the day's WhatsApp messages that were free (ad windows, customer-initiated).
  free_percent smallint check (free_percent between 0 and 100),
  first_response_seconds integer check (first_response_seconds >= 0),
  -- Share of the conversations handled by the AI alone.
  auto_percent smallint check (auto_percent between 0 and 100),
  updated_at timestamptz not null default now(),
  primary key (shop_id, day)
);
comment on table public.daily_stats is 'One row per day: costs and activity. Rolled up by a backend job from messages, ai_runs and orders.';
create trigger daily_stats_touch_updated_at before update on public.daily_stats for each row execute function app.touch_updated_at();

create table public.shop_metrics (
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- first_response_seconds, ai_handled_percent, conversion_percent, confirmation_percent, delivery_percent, return_percent,
  -- revenue_today_dh, conversations_delta_percent, orders_delta_vs_yesterday, free_share_percent, blocked_this_week,
  -- blocked_top_word_count, questions_asked_before, voice_notes_transcribed, last_reply_seconds, ai_uptime_hours.
  metric text not null check (metric ~ '^[a-z][a-z0-9_]*$'),
  value numeric not null,
  -- Change over the previous period (points, seconds or percent depending on the metric).
  delta numeric,
  -- Text that goes with the figure (the banned phrase blocked most often...).
  label text,
  computed_at timestamptz not null default now(),
  primary key (shop_id, metric)
);
comment on table public.shop_metrics is 'Headline figures of « Accueil » and « Statistiques », refreshed by a backend job.';

-- ---------------------------------------------------------------------------------------------------------------------
-- Activity feed
-- ---------------------------------------------------------------------------------------------------------------------

create table public.activity_events (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  kind public.activity_kind not null,
  occurred_at timestamptz not null default now(),
  customer_id uuid,
  conversation_id uuid,
  order_id uuid,
  escalation_id uuid,
  product_id uuid,
  metal public.metal,
  -- order_to_validate: the order total.
  amount_dh numeric(10, 2) check (amount_dh >= 0),
  -- reply_blocked: the banned phrase.
  word text,
  -- seller_answered: whether the answer was kept for all customers.
  remembered boolean not null default false,
  unique (id, shop_id),
  constraint activity_customer_fk foreign key (customer_id, shop_id) references public.customers (id, shop_id) on delete set null (customer_id),
  constraint activity_conversation_fk foreign key (conversation_id, shop_id) references public.conversations (id, shop_id) on delete set null (conversation_id),
  constraint activity_order_fk foreign key (order_id, shop_id) references public.orders (id, shop_id) on delete set null (order_id),
  constraint activity_escalation_fk foreign key (escalation_id, shop_id) references public.escalations (id, shop_id) on delete set null (escalation_id),
  constraint activity_product_fk foreign key (product_id, shop_id) references public.products (id, shop_id) on delete set null (product_id)
);
comment on table public.activity_events is '« Ce qui s’est passé »: the latest events of the shop, newest first. Each one points to the screen where it is handled.';
create index activity_events_shop_idx on public.activity_events (shop_id, occurred_at desc);
create index activity_events_customer_idx on public.activity_events (customer_id, shop_id) where customer_id is not null;
create index activity_events_conversation_idx on public.activity_events (conversation_id, shop_id) where conversation_id is not null;
create index activity_events_order_idx on public.activity_events (order_id, shop_id) where order_id is not null;
create index activity_events_escalation_idx on public.activity_events (escalation_id, shop_id) where escalation_id is not null;
create index activity_events_product_idx on public.activity_events (product_id, shop_id) where product_id is not null;

-- Costs and figures are for the owner and the admins; the feed is for every member.
call app.secure_table('public.ai_runs', readers => 'admins');
call app.secure_table('public.daily_stats', readers => 'admins');
call app.secure_table('public.shop_metrics', readers => 'admins');
call app.secure_table('public.activity_events');
