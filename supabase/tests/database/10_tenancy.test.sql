-- Isolation between shops, the rights of each role, and the rules the backend relies on.
-- Fixtures live inside the transaction and are rolled back with it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(44);

-- Two shops, three users: owner and agent of A, owner of B.
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, created_at, updated_at) values
  ('00000000-0000-0000-0000-000000000000', 'a1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-a@test.local', 'x', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'a2222222-2222-4222-8222-222222222222', 'authenticated', 'authenticated', 'agent-a@test.local', 'x', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'b1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-b@test.local', 'x', now(), now());
insert into public.shops (id, name) values ('a0000000-0000-4000-8000-00000000000a', 'Shop A'), ('b0000000-0000-4000-8000-00000000000b', 'Shop B');
insert into public.shop_members (shop_id, user_id, role) values
  ('a0000000-0000-4000-8000-00000000000a', 'a1111111-1111-4111-8111-111111111111', 'owner'),
  ('a0000000-0000-4000-8000-00000000000a', 'a2222222-2222-4222-8222-222222222222', 'agent'),
  ('b0000000-0000-4000-8000-00000000000b', 'b1111111-1111-4111-8111-111111111111', 'owner');

insert into public.categories (id, shop_id, name) values
  ('a0000004-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'Bagues'),
  ('b0000004-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-00000000000b', 'Bagues');
insert into public.products (id, shop_id, name, category_id, price_dh, option1_name, option2_name) values
  ('a0000001-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'Bague A', 'a0000004-0000-4000-8000-000000000001', 100, 'Finition', 'Taille'),
  ('b0000001-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-00000000000b', 'Bague B', 'b0000004-0000-4000-8000-000000000001', 100, 'Finition', 'Taille');
insert into public.variants (id, shop_id, product_id, option1, option2, stock) values
  ('a0000002-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000001-0000-4000-8000-000000000001', 'Doré', '52', 5),
  ('b0000002-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-00000000000b', 'b0000001-0000-4000-8000-000000000001', 'Doré', '52', 5);
insert into public.customers (id, shop_id, name, wa_id, phone) values
  ('a0000003-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'Cliente A', '212600000001', '+212600000001'),
  ('b0000003-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-00000000000b', 'Cliente B', '212600000002', '+212600000002');
insert into public.daily_stats (shop_id, day, ai_cost_dh) values ('a0000000-0000-4000-8000-00000000000a', current_date, 1);

-- Helper used while still postgres: becomes the user (role authenticated with that identity).
create function pg_temp.become(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------
-- Owner of A
-- ---------------------------------------------------------------------------------------------------------------------
select pg_temp.become('a1111111-1111-4111-8111-111111111111');

select is((select count(*)::int from public.shops), 1, 'owner A sees one shop');
select is((select name from public.shops), 'Shop A', '... which is A');
select is((select count(*)::int from public.products), 1, 'owner A sees only A''s jewels');
select is((select count(*)::int from public.customers), 1, 'owner A sees only A''s customers');
select is((select count(*)::int from public.products where shop_id = 'b0000000-0000-4000-8000-00000000000b'), 0, 'owner A sees nothing of B when asking for it');
select is((select count(*)::int from public.daily_stats), 1, 'owner A reads the daily figures');

select lives_ok($$update public.shops set name = 'Shop A bis' where id = 'a0000000-0000-4000-8000-00000000000a'$$, 'owner A renames the shop');
select throws_ok($$update public.shops set last_order_number = 0 where id = 'a0000000-0000-4000-8000-00000000000a'$$, '42501', null, 'owner A cannot rewrite the order counter');
select throws_ok($$update public.shops set timezone = 'Mars/Base' where id = 'a0000000-0000-4000-8000-00000000000a'$$, '42501', null, 'owner A cannot change the time zone');

select throws_ok(
  $$insert into public.products (shop_id, name, category_id, price_dh) values ('b0000000-0000-4000-8000-00000000000b', 'Intrus', 'b0000004-0000-4000-8000-000000000001', 1)$$,
  '42501', null, 'owner A cannot insert into B');
select is_empty($$update public.products set name = 'Piraté' where id = 'b0000001-0000-4000-8000-000000000001' returning 1$$, 'owner A updates none of B''s jewels');
select is_empty($$delete from public.products where id = 'b0000001-0000-4000-8000-000000000001' returning 1$$, 'owner A deletes none of B''s jewels');
select throws_ok($$update public.products set shop_id = 'b0000000-0000-4000-8000-00000000000b' where id = 'a0000001-0000-4000-8000-000000000001'$$, '42501', null, 'owner A cannot move a jewel to B');
select throws_ok(
  $$insert into public.variants (shop_id, product_id, option1, option2) values ('a0000000-0000-4000-8000-00000000000a', 'b0000001-0000-4000-8000-000000000001', 'Argenté', '54')$$,
  '23503', null, 'a variant of A cannot point at a jewel of B');
select throws_ok(
  $$update public.variants set photo_path = 'b0000000-0000-4000-8000-00000000000b/x.jpg' where id = 'a0000002-0000-4000-8000-000000000001'$$,
  '23514', null, 'a photo path in another shop''s folder is refused');
select throws_ok(
  $$update public.variants set photo_path = 'a0000000-0000-4000-8000-00000000000a/../b/x.jpg' where id = 'a0000002-0000-4000-8000-000000000001'$$,
  '23514', null, 'a photo path that climbs out of the folder is refused');
select throws_ok($$update public.variants set stock = 1000000 where id = 'a0000002-0000-4000-8000-000000000001'$$, '42501', null, 'the stock is not written directly by the app');
select is(public.adjust_stock('a0000002-0000-4000-8000-000000000001', -2), 3, 'adjust_stock takes 2 off the stock of A (5 -> 3)');
select is(public.adjust_stock('a0000002-0000-4000-8000-000000000001', -10), 0, 'adjust_stock never goes below 0');
select is(public.adjust_stock('b0000002-0000-4000-8000-000000000001', -1), null, 'adjust_stock does nothing on a variant of B');

select throws_ok($$insert into public.orders (shop_id, customer_id, subtotal_dh, total_dh, city_name) values ('a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 1, 1, 'Agadir')$$, '42501', null, 'the app cannot create an order (the API does)');
select throws_ok($$select * from public.knowledge_embeddings$$, '42501', null, 'the embeddings are not readable by the app');
select throws_ok($$insert into public.banned_phrases (shop_id, phrase) values ('a0000000-0000-4000-8000-00000000000a', 'a')$$, '23514', null, 'a one-letter banned phrase is refused');
select lives_ok($$insert into public.banned_phrases (shop_id, phrase) values ('a0000000-0000-4000-8000-00000000000a', 'garanti 10 ans')$$, 'owner A adds a banned phrase');
select throws_ok($$insert into public.banned_phrases (shop_id, phrase) values ('a0000000-0000-4000-8000-00000000000a', ' Garanti 10 ANS ')$$, '23505', null, 'the same phrase twice (case and spaces aside) is refused');

-- ---------------------------------------------------------------------------------------------------------------------
-- Agent of A (reads the shop's life, not its figures)
-- ---------------------------------------------------------------------------------------------------------------------
reset role;
select pg_temp.become('a2222222-2222-4222-8222-222222222222');

select is((select count(*)::int from public.customers), 1, 'the agent of A reads the customers');
select is((select count(*)::int from public.daily_stats), 0, 'the agent of A does not read the costs');
select throws_ok($$insert into public.cities (shop_id, name, delivery_hours) values ('a0000000-0000-4000-8000-00000000000a', 'Fès', 48)$$, '42501', null, 'the agent of A cannot edit the delivery table');
select is(public.adjust_stock('a0000002-0000-4000-8000-000000000001', 1), null, 'the agent of A cannot move the stock');

-- ---------------------------------------------------------------------------------------------------------------------
-- Owner of B and anonymous
-- ---------------------------------------------------------------------------------------------------------------------
reset role;
select pg_temp.become('b1111111-1111-4111-8111-111111111111');
select is((select count(*)::int from public.customers), 1, 'owner B sees only B''s customer');
select is((select name from public.customers), 'Cliente B', '... who is Cliente B');

reset role;
set local role anon;
select throws_ok($$select * from public.customers$$, '42501', null, 'anonymous reads nothing');
select throws_ok($$select public.adjust_stock('a0000002-0000-4000-8000-000000000001', 1)$$, '42501', null, 'anonymous cannot call adjust_stock');
reset role;

-- ---------------------------------------------------------------------------------------------------------------------
-- What the backend relies on (as the API: postgres here)
-- ---------------------------------------------------------------------------------------------------------------------
select is(
  (select last_order_number from public.shops where id = 'a0000000-0000-4000-8000-00000000000a'), 1000,
  'a new shop starts its orders at #1001');
insert into public.orders (id, shop_id, customer_id, subtotal_dh, total_dh, city_name)
  values ('a0000004-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 100, 100, 'Agadir');
select is((select number from public.orders where id = 'a0000004-0000-4000-8000-000000000001'), 1001, 'the first order takes #1001');
select throws_ok($$update public.orders set number = 5 where id = 'a0000004-0000-4000-8000-000000000001'$$, '55000', null, 'the number of an order never changes');
select throws_ok(
  $$insert into public.orders (shop_id, customer_id, subtotal_dh, total_dh, city_name) values ('a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 100, 90, 'Agadir')$$,
  '23514', null, 'a total that is not subtotal - discount + fee is refused');
select throws_ok(
  $$insert into public.orders (shop_id, customer_id, status, subtotal_dh, total_dh) values ('a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 'confirmed', 100, 100)$$,
  '23514', null, 'a confirmed order must know its city (a draft need not)');

insert into public.order_events (id, shop_id, order_id, actor, kind) values
  ('a0000005-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000004-0000-4000-8000-000000000001', 'ai', 'created');
select throws_ok($$update public.order_events set note = 'x' where id = 'a0000005-0000-4000-8000-000000000001'$$, '55000', null, 'the history of an order is append-only');

insert into public.conversations (id, shop_id, customer_id) values ('a0000006-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001');
select lives_ok(
  $$insert into public.messages (shop_id, conversation_id, kind, sender, wa_message_id, media_path)
    values ('a0000000-0000-4000-8000-00000000000a', 'a0000006-0000-4000-8000-000000000001', 'voice', 'customer', 'wamid.1', 'a0000000-0000-4000-8000-00000000000a/voice.ogg')$$,
  'a voice note is stored before it is transcribed');
select lives_ok(
  $$insert into public.messages (shop_id, conversation_id, kind, sender, wa_message_id, body)
    values ('a0000000-0000-4000-8000-00000000000a', 'a0000006-0000-4000-8000-000000000001', 'text', 'customer', 'wamid.1', 'doublon')
    on conflict (shop_id, wa_message_id) do nothing$$,
  'a webhook received twice is stored once (on conflict do nothing works)');
select is((select count(*)::int from public.messages where wa_message_id = 'wamid.1'), 1, '... and there is still one message');
select throws_ok(
  $$insert into public.messages (shop_id, conversation_id, kind, sender, body) values ('a0000000-0000-4000-8000-00000000000a', 'a0000006-0000-4000-8000-000000000001', 'text', 'ai', null)$$,
  '23514', null, 'a text message needs a body');
select throws_ok(
  $$insert into public.messages (shop_id, conversation_id, kind, sender, payload) values ('a0000000-0000-4000-8000-00000000000a', 'a0000006-0000-4000-8000-000000000001', 'recap', 'ai', '{"lines": []}')$$,
  '23514', null, 'an order summary needs its total, address and question');

select * from finish();
rollback;
