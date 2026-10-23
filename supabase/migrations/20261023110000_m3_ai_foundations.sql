-- M3 foundations: which prompt wrote a reply, and the sandbox (a conversation with the AI that never reaches a real customer).

alter table public.ai_runs
  add column prompt_version text check (char_length(btrim(prompt_version)) > 0),
  add column sandbox boolean not null default false;
comment on column public.ai_runs.prompt_version is 'Version of the instructions that produced the run (`v1`...), to know which prompt wrote which answer.';
comment on column public.ai_runs.sandbox is 'The run was made in the sandbox: it is not counted in the costs of the shop.';

-- One sandbox customer and one sandbox conversation per shop. They stay out of the lists, the figures and the costs.
alter table public.customers add column is_sandbox boolean not null default false;
alter table public.conversations add column is_sandbox boolean not null default false;
comment on column public.customers.is_sandbox is 'The test customer of the sandbox (never a real person).';
comment on column public.conversations.is_sandbox is 'The conversation of the sandbox: the AI runs on it, nothing is sent to WhatsApp.';
create unique index customers_one_sandbox_idx on public.customers (shop_id) where is_sandbox;
create unique index conversations_one_sandbox_idx on public.conversations (shop_id) where is_sandbox;
