-- Learned answers: one vector per form of the question (as written; with its darija versions).
begin;
create extension if not exists pgtap with schema extensions;
select plan(5);

select has_column('public', 'knowledge_embeddings', 'form', 'a vector says which form of the question it is');
select col_default_is('public', 'knowledge_embeddings', 'form', 'fr', 'the vectors computed before are the question as written');
select col_is_pk('public', 'knowledge_embeddings', array['entry_id', 'form'], 'an answer has one vector per form');

insert into public.shops (id, name) values ('d0000000-0000-4000-8000-00000000000d', 'Shop D');
insert into public.knowledge_entries (id, shop_id, question, answer) values ('d0000001-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-00000000000d', 'Livrez-vous le dimanche ?', 'Oui.');
insert into public.knowledge_embeddings (entry_id, shop_id, form, embedding, model)
  values ('d0000001-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-00000000000d', 'fr', array_fill(0.1::real, array[1536])::extensions.vector, 'test'),
         ('d0000001-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-00000000000d', 'mix', array_fill(0.2::real, array[1536])::extensions.vector, 'test');
select throws_ok(
  $$insert into public.knowledge_embeddings (entry_id, shop_id, form, embedding, model) values ('d0000001-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-00000000000d', 'fr', array_fill(0.3::real, array[1536])::extensions.vector, 'test')$$,
  '23505', null, 'the same form twice is refused');

update public.knowledge_entries set question = 'Livrez-vous le week-end ?' where id = 'd0000001-0000-4000-8000-000000000001';
select is((select count(*)::int from public.knowledge_embeddings where entry_id = 'd0000001-0000-4000-8000-000000000001'), 0, 'editing the question drops every vector');

select * from finish();
rollback;
