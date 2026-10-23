-- One turn of the AI at a time per conversation: the job that runs a turn claims the conversation (with a time, so a claim
-- left by a crash expires), and a second job for the same conversation waits instead of answering twice.
alter table public.conversations add column agent_turn_claimed_at timestamptz;
comment on column public.conversations.agent_turn_claimed_at is 'Set while the AI is writing a reply on this conversation; a claim older than 5 minutes is ignored.';
