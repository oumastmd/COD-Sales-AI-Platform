-- A learned answer is found from a question asked in any way: the platform no longer translates what customers write into French, so each
-- answer has two vectors: its question as the seller wrote it ('fr', the one that always existed) and that question together with its
-- darija versions, in Arabic letters and in Latin letters ('mix'). A customer's words are compared with both and the closer counts
-- (measured with the real embedding model: one text holding the three writings tells the answers apart better than three vectors).
-- The backend adds the 'mix' vector to the answers that lack it.
alter table public.knowledge_embeddings
  add column form text not null default 'fr' check (form in ('fr', 'mix'));
alter table public.knowledge_embeddings drop constraint knowledge_embeddings_pkey;
alter table public.knowledge_embeddings add primary key (entry_id, form);
comment on column public.knowledge_embeddings.form is 'fr = the question as written; mix = the question with its darija versions (Arabic and Latin letters) in one text.';
