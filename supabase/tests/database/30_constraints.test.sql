-- Rules the database enforces by itself. Everything is rolled back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

insert into public.shops (id, name) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Shop A');
insert into public.customers (id, shop_id, name, wa_id, phone) values
  ('ca111111-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'Cliente', '212600000001', '+212600000001');
insert into public.conversations (id, shop_id, customer_id) values ('c1111111-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'ca111111-0000-4000-8000-000000000001');

-- customers
select lives_ok($$insert into public.customers (shop_id, name, wa_id) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Sans numéro', '212600000002')$$, 'a customer can be known by her WhatsApp id alone');
select lives_ok($$insert into public.customers (shop_id, name, phone) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Étrangère', '+33612345678')$$, 'a foreign phone number is accepted');
select throws_ok($$insert into public.customers (shop_id, name) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Introuvable')$$, '23514', null, 'a customer needs a WhatsApp id or a phone');

-- messages
select lives_ok($$insert into public.messages (shop_id, conversation_id, kind, sender) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'voice', 'customer')$$, 'a voice note is stored before it is transcribed');
select lives_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, media_path) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'image', 'customer', 'aaaaaaaa-0000-4000-8000-000000000001/chat/photo.jpg')$$, 'a customer can send a photo');
select lives_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, payload) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'location', 'customer', '{"latitude": 30.4, "longitude": -9.6}')$$, 'a location is stored');
select throws_ok($$insert into public.messages (shop_id, conversation_id, kind, sender) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'text', 'customer')$$, '23514', null, 'a text message needs its text');
select throws_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, payload) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'recap', 'ai', '{"total": "10 DH"}')$$, '23514', null, 'an order summary needs its lines');
select throws_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, system_event) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'system', 'system', 'reply_blocked')$$, '23514', null, 'a blocked-reply line needs the phrase');
select throws_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, media_path) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'image', 'customer', 'bbbbbbbb-0000-4000-8000-000000000002/x.jpg')$$, '23514', null, 'a file path cannot point into another shop');
select lives_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, body, wa_message_id) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'text', 'customer', 'Salam', 'wamid.X1')$$, 'a message with a wamid is stored');
select lives_ok($$insert into public.messages (shop_id, conversation_id, kind, sender, body, wa_message_id) values ('aaaaaaaa-0000-4000-8000-000000000001', 'c1111111-0000-4000-8000-000000000001', 'text', 'customer', 'Salam', 'wamid.X1') on conflict (shop_id, wa_message_id) do nothing$$, 'the same webhook received twice is ignored (upsert on the wamid)');
select is((select count(*) from public.messages where wa_message_id = 'wamid.X1'), 1::bigint, 'and stored once');

-- orders
select lives_ok($$insert into public.orders (shop_id, customer_id, subtotal_dh, total_dh) values ('aaaaaaaa-0000-4000-8000-000000000001', 'ca111111-0000-4000-8000-000000000001', 100, 100)$$, 'a draft order can lack its city');
select is((select max(number) from public.orders where shop_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 1001, 'the first order of a shop is #1001');
select lives_ok($$insert into public.orders (shop_id, customer_id, subtotal_dh, delivery_fee_dh, total_dh, city_name, status, number) values ('aaaaaaaa-0000-4000-8000-000000000001', 'ca111111-0000-4000-8000-000000000001', 100, 19, 119, 'Agadir', 'to_validate', 1050)$$, 'an order can come with its own number');
select is((select last_order_number from public.shops where id = 'aaaaaaaa-0000-4000-8000-000000000001'), 1050, 'the counter of the shop follows');
select throws_ok($$insert into public.orders (shop_id, customer_id, subtotal_dh, delivery_fee_dh, total_dh, city_name) values ('aaaaaaaa-0000-4000-8000-000000000001', 'ca111111-0000-4000-8000-000000000001', 100, 19, 100, 'Agadir')$$, '23514', null, 'the total must be subtotal - discount + delivery');
select throws_ok($$insert into public.orders (shop_id, customer_id, subtotal_dh, total_dh, status) values ('aaaaaaaa-0000-4000-8000-000000000001', 'ca111111-0000-4000-8000-000000000001', 100, 100, 'confirmed')$$, '23514', null, 'a confirmed order must know its city');
select throws_ok($$update public.orders set number = 5 where number = 1001$$, '55000', null, 'the number of an order never changes');
select lives_ok($$insert into public.order_events (shop_id, order_id, actor, kind) select shop_id, id, 'ai', 'created' from public.orders where number = 1001$$, 'an event is added to the history');
select throws_ok($$update public.order_events set note = 'changé'$$, '55000', null, 'the history is append-only');

-- catalog
select throws_ok($$insert into public.offers (shop_id, name, kind, starts_on, ends_on, active) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Incomplète', 'second_half_price', '2026-11-01', '2026-11-15', true)$$, '23514', null, 'an active offer must carry what the server needs');
select lives_ok($$insert into public.offers (shop_id, name, kind, starts_on, ends_on, active) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Brouillon', 'second_half_price', '2026-11-01', '2026-11-15', false)$$, 'an offer that is switched off can be incomplete');
select throws_ok($$insert into public.banned_phrases (shop_id, phrase) values ('aaaaaaaa-0000-4000-8000-000000000001', 'a')$$, '23514', null, 'a one-letter banned phrase would block everything');

-- sort order
select lives_ok($$insert into public.cities (shop_id, name, delivery_hours) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Agadir', 24), ('aaaaaaaa-0000-4000-8000-000000000001', 'Rabat', 48)$$, 'cities are added');
select is((select array_agg(name order by sort_order) from public.cities where shop_id = 'aaaaaaaa-0000-4000-8000-000000000001'), array['Agadir', 'Rabat'], 'a new city goes to the bottom of the list');

select * from finish();
rollback;
