-- What the AI writes for the seller in French (the question it asks, the summary of the situation, the summary of a request for a
-- human) also comes in Arabic: the app is entirely in Arabic for a seller who chose it. Filled by a background job right after the
-- question or the request is created (the same task as the French translation of the customer's messages); null until then and
-- for what was written before.
alter table public.escalations
  add column question_ar text check (char_length(question_ar) <= 2000),
  add column summary_ar text check (char_length(summary_ar) <= 4000);
comment on column public.escalations.question_ar is 'The question for the seller in Arabic (question_fr translated); null until the translation job has run.';
comment on column public.escalations.summary_ar is 'The summary of the situation in Arabic (summary translated); null until the translation job has run.';

alter table public.human_requests
  add column summary_ar text check (char_length(summary_ar) <= 4000);
comment on column public.human_requests.summary_ar is 'The summary of the request in Arabic (summary translated); null until the translation job has run.';
