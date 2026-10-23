-- When the AI does not know: the questions it asks the seller, the requests sent to a human, what it learns, and what it must
-- never say. The seller answers through the API (the answer is sent to the customer); the learned answers and the banned phrases
-- are edited from the app.

create type public.escalation_reason as enum ('unknown', 'city', 'blocked', 'complaint');
comment on type public.escalation_reason is
  'unknown: no answer known; city: delivery city not in the table; blocked: the pre-send check refused the reply; complaint: unhappy customer.';

create type public.escalation_status as enum ('open', 'answered', 'dismissed');
create type public.answer_scope as enum ('general', 'particular');
comment on type public.answer_scope is 'general: remembered for all customers (becomes a knowledge entry); particular: this case only.';

create type public.human_request_kind as enum ('complaint', 'exchange', 'return');
create type public.human_request_status as enum ('open', 'handled');

-- ---------------------------------------------------------------------------------------------------------------------
-- Questions of the AI
-- ---------------------------------------------------------------------------------------------------------------------

create table public.escalations (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- Null for a question raised in the sandbox.
  conversation_id uuid,
  from_sandbox boolean not null default false,
  reason public.escalation_reason not null,
  status public.escalation_status not null default 'open',
  created_at timestamptz not null default now(),
  -- The customer's words, their French translation (when not French), and the question in plain French.
  question text not null check (char_length(question) <= 2000),
  question_translation_fr text check (char_length(question_translation_fr) <= 2000),
  question_fr text not null check (char_length(question_fr) <= 2000),
  summary text not null default '' check (char_length(summary) <= 2000),
  -- reason = city: the city asked for.
  city_name text check (char_length(city_name) <= 80),
  -- reason = blocked: the reply the check refused, and the banned phrase it contained.
  blocked_draft text check (char_length(blocked_draft) <= 4096),
  blocked_phrase text,
  -- Suggested answers: [{"text": "...", "adapted": "..."}] (in French, and as the AI would send it).
  suggestions jsonb not null default '[]',
  -- The scope proposed by default.
  proposed_scope public.answer_scope not null default 'general',
  -- The seller's answer.
  answer_text text check (char_length(answer_text) <= 2000),
  answer_scope public.answer_scope,
  answered_at timestamptz,
  answered_by uuid,
  unique (id, shop_id),
  constraint escalations_conversation_fk foreign key (conversation_id, shop_id) references public.conversations (id, shop_id) on delete cascade,
  constraint escalations_answered_by_fk foreign key (shop_id, answered_by) references public.shop_members (shop_id, user_id) on delete set null (answered_by),
  constraint escalations_suggestions_check check (jsonb_typeof(suggestions) = 'array' and jsonb_array_length(suggestions) <= 10),
  constraint escalations_blocked_check check ((reason = 'blocked') = (blocked_phrase is not null)),
  constraint escalations_city_check check ((reason = 'city') = (city_name is not null)),
  constraint escalations_origin_check check (from_sandbox or conversation_id is not null),
  constraint escalations_answer_check check ((status = 'answered') = (answer_text is not null and answer_scope is not null and answered_at is not null))
);
comment on table public.escalations is '« Questions de l’IA »: what the AI could not answer. Open ones are handled oldest first.';
create index escalations_shop_status_idx on public.escalations (shop_id, status, created_at);
create index escalations_conversation_idx on public.escalations (conversation_id, shop_id) where conversation_id is not null;
create index escalations_answered_by_idx on public.escalations (shop_id, answered_by) where answered_by is not null;

create table public.human_requests (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  conversation_id uuid not null,
  kind public.human_request_kind not null,
  order_id uuid,
  status public.human_request_status not null default 'open',
  created_at timestamptz not null default now(),
  summary text not null default '' check (char_length(summary) <= 2000),
  -- What the AI already told the customer (it promises nothing).
  ai_said text not null default '' check (char_length(ai_said) <= 2000),
  handled_at timestamptz,
  handled_by uuid,
  unique (id, shop_id),
  constraint human_requests_conversation_fk foreign key (conversation_id, shop_id) references public.conversations (id, shop_id) on delete cascade,
  constraint human_requests_order_fk foreign key (order_id, shop_id) references public.orders (id, shop_id) on delete set null (order_id),
  constraint human_requests_handled_by_fk foreign key (shop_id, handled_by) references public.shop_members (shop_id, user_id) on delete set null (handled_by),
  constraint human_requests_handled_check check ((status = 'handled') = (handled_at is not null))
);
comment on table public.human_requests is '« À traiter par un humain »: complaints, exchanges and returns. The AI promises nothing about them.';
create index human_requests_shop_status_idx on public.human_requests (shop_id, status, created_at);
create index human_requests_conversation_idx on public.human_requests (conversation_id, shop_id);
create index human_requests_order_idx on public.human_requests (order_id, shop_id) where order_id is not null;
create index human_requests_handled_by_idx on public.human_requests (shop_id, handled_by) where handled_by is not null;

-- ---------------------------------------------------------------------------------------------------------------------
-- What the AI learned, and what it must never say
-- ---------------------------------------------------------------------------------------------------------------------

create table public.knowledge_entries (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  question text not null check (char_length(btrim(question)) between 1 and 500),
  answer text not null check (char_length(btrim(answer)) between 1 and 2000),
  -- Where it was learned: the customer who asked and the question of the AI.
  source_customer_id uuid,
  source_escalation_id uuid,
  -- How many times the AI reused the answer.
  uses integer not null default 0 check (uses >= 0),
  -- Deleting an answer in the app switches it off (the 5-second undo switches it back on); the backend purges old ones.
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  constraint knowledge_source_customer_fk foreign key (source_customer_id, shop_id) references public.customers (id, shop_id) on delete set null (source_customer_id),
  constraint knowledge_source_escalation_fk foreign key (source_escalation_id, shop_id) references public.escalations (id, shop_id) on delete set null (source_escalation_id)
);
comment on table public.knowledge_entries is '« Ce que l’IA a appris »: answers the seller asked the AI to remember for all customers. Searched by similarity (knowledge_embeddings).';
create index knowledge_entries_shop_idx on public.knowledge_entries (shop_id, created_at desc);
create index knowledge_entries_customer_idx on public.knowledge_entries (source_customer_id, shop_id) where source_customer_id is not null;
create index knowledge_entries_escalation_idx on public.knowledge_entries (source_escalation_id, shop_id) where source_escalation_id is not null;
create trigger knowledge_entries_touch_updated_at before update on public.knowledge_entries for each row execute function app.touch_updated_at();

-- The vector of a question, kept apart: the app never needs it and a stale one must not survive an edit.
create table public.knowledge_embeddings (
  entry_id uuid primary key,
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- OpenAI text-embedding-3-small, 1536 dimensions, of the question as it was when the vector was computed.
  embedding extensions.vector(1536) not null,
  model text not null,
  created_at timestamptz not null default now(),
  constraint knowledge_embeddings_entry_fk foreign key (entry_id, shop_id) references public.knowledge_entries (id, shop_id) on delete cascade
);
comment on table public.knowledge_embeddings is 'Embedding of each learned question. Written and searched by the backend only (no grant to the app).';
create index knowledge_embeddings_shop_idx on public.knowledge_embeddings (shop_id);
create index knowledge_embeddings_vector_idx on public.knowledge_embeddings using hnsw (embedding extensions.vector_cosine_ops);

-- Editing a question makes its vector wrong: drop it, the backend computes the new one.
create function app.drop_stale_embedding() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.question is distinct from old.question then
    delete from public.knowledge_embeddings where entry_id = new.id;
  end if;
  return new;
end
$$;
create trigger knowledge_entries_drop_stale_embedding after update of question on public.knowledge_entries
  for each row execute function app.drop_stale_embedding();

create table public.banned_phrases (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  phrase text not null check (char_length(btrim(phrase)) between 3 and 200),
  -- fr, ar, darija...; null when it applies to every language.
  language text,
  created_at timestamptz not null default now(),
  unique (id, shop_id)
);
comment on table public.banned_phrases is 'Phrases the pre-send check blocks (« or massif », « garanti à vie »...). The same phrase cannot be listed twice.';
create unique index banned_phrases_shop_phrase_key on public.banned_phrases (shop_id, lower(btrim(phrase)));

-- Questions and requests are answered through the API. The seller corrects or switches off what the AI learned (no hard delete,
-- no insert: answers are learned by the backend) and edits the banned phrases.
call app.secure_table('public.escalations');
call app.secure_table('public.human_requests');
call app.secure_table('public.knowledge_entries', 'update', columns => array['question', 'answer', 'active']);
call app.secure_table('public.banned_phrases', 'edit');

-- Embeddings: row level security on, no policy and no grant for the app. Only the backend reads and writes them.
alter table public.knowledge_embeddings enable row level security;
grant all on public.knowledge_embeddings to service_role;
