-- The running summary of a conversation covers the messages up to a point: this marker says where, so that the summary job
-- only reads what is new (and a replayed job does nothing).
alter table public.conversations add column summary_until_seq bigint check (summary_until_seq > 0);
comment on column public.conversations.summary_until_seq is '`messages.seq` of the last message the summary covers; null while there is no summary.';

-- The summary is one more kind of AI call.
alter table public.ai_runs drop constraint ai_runs_purpose_check;
alter table public.ai_runs add constraint ai_runs_purpose_check check (purpose in ('agent', 'transcription', 'embedding', 'translation', 'summary'));
