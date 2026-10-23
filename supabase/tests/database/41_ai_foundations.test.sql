-- M3 foundations: prompt version, sandbox flags. Everything is rolled back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(14);

insert into public.shops (id, name) values ('a0000000-0000-4000-8000-00000000000a', 'Shop A');
insert into public.customers (id, shop_id, name, wa_id, is_sandbox) values
  ('a0000003-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'Bac à sable', '212600000001', true);
insert into public.conversations (id, shop_id, customer_id, is_sandbox) values
  ('a0000004-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', true);

select throws_ok($$insert into public.customers (shop_id, name, wa_id, is_sandbox) values ('a0000000-0000-4000-8000-00000000000a', 'Autre', '212600000002', true)$$, '23505', null, 'a shop has one sandbox customer');
select lives_ok($$insert into public.customers (id, shop_id, name, wa_id) values ('a0000003-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-00000000000a', 'Vraie cliente', '212600000003')$$, 'real customers are not limited');
select throws_ok($$insert into public.conversations (shop_id, customer_id, is_sandbox) values ('a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000002', true)$$, '23505', null, 'a shop has one sandbox conversation');
select is((select is_sandbox from public.conversations where customer_id = 'a0000003-0000-4000-8000-000000000002' limit 1), null, 'no conversation yet for the real customer (flag defaults to false when created)');

insert into public.ai_runs (shop_id, model, prompt_version, sandbox) values ('a0000000-0000-4000-8000-00000000000a', 'gpt-4o-mini', 'v1', true);
select is((select sandbox from public.ai_runs limit 1), true, 'a run remembers it was made in the sandbox');
select is((select prompt_version from public.ai_runs limit 1), 'v1', 'a run remembers its prompt version');
select throws_ok($$insert into public.ai_runs (shop_id, model, prompt_version) values ('a0000000-0000-4000-8000-00000000000a', 'gpt-4o-mini', ' ')$$, '23514', null, 'a prompt version is not blank');

-- Summary marker and purposes
select lives_ok($$insert into public.ai_runs (shop_id, model, purpose) values ('a0000000-0000-4000-8000-00000000000a', 'gpt-4o-mini', 'summary')$$, 'a summary is a kind of run');
select throws_ok($$insert into public.ai_runs (shop_id, model, purpose) values ('a0000000-0000-4000-8000-00000000000a', 'gpt-4o-mini', 'chitchat')$$, '23514', null, 'a run has a known purpose');
select throws_ok($$update public.conversations set summary_until_seq = 0 where id = 'a0000004-0000-4000-8000-000000000001'$$, '23514', null, 'the summary marker is positive');

-- Sandbox orders
insert into public.orders (id, shop_id, customer_id, subtotal_dh, total_dh) values
  ('a0000009-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000002', 100, 100);
insert into public.orders (id, shop_id, customer_id, subtotal_dh, total_dh, is_sandbox) values
  ('a0000009-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 100, 100, true),
  ('a0000009-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 100, 100, true);
select is((select number from public.orders where id = 'a0000009-0000-4000-8000-000000000001'), 1001, 'a real order takes the first number');
select is((select array_agg(number order by number) from public.orders where is_sandbox), array[10000000, 10000001], 'sandbox orders are numbered apart');
select is((select last_order_number from public.shops where id = 'a0000000-0000-4000-8000-00000000000a'), 1001, 'sandbox orders do not move the shop counter');
select throws_ok($$insert into public.orders (shop_id, customer_id, subtotal_dh, total_dh, number) values ('a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000002', 1, 1, 10000005)$$, '23514', null, 'a real order cannot take a sandbox number');

select * from finish();
rollback;
