-- M2 foundations: backend-only tables, the agent action log, the order version. Everything is rolled back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(22);

insert into auth.users (instance_id, id, aud, role, email, encrypted_password, created_at, updated_at) values
  ('00000000-0000-0000-0000-000000000000', 'a1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-a@test.local', 'x', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'a2222222-2222-4222-8222-222222222222', 'authenticated', 'authenticated', 'agent-a@test.local', 'x', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'b1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-b@test.local', 'x', now(), now());
insert into public.shops (id, name) values ('a0000000-0000-4000-8000-00000000000a', 'Shop A'), ('b0000000-0000-4000-8000-00000000000b', 'Shop B');
insert into public.shop_members (shop_id, user_id, role) values
  ('a0000000-0000-4000-8000-00000000000a', 'a1111111-1111-4111-8111-111111111111', 'owner'),
  ('a0000000-0000-4000-8000-00000000000a', 'a2222222-2222-4222-8222-222222222222', 'agent'),
  ('b0000000-0000-4000-8000-00000000000b', 'b1111111-1111-4111-8111-111111111111', 'owner');

insert into public.whatsapp_channels (shop_id, phone_number_id) values ('a0000000-0000-4000-8000-00000000000a', '111');
insert into public.whatsapp_webhook_events (shop_id, signature_valid, event_type, payload) values ('a0000000-0000-4000-8000-00000000000a', true, 'messages', '{}');
insert into public.domain_events (shop_id, type, actor, subject_type, subject_id) values
  ('a0000000-0000-4000-8000-00000000000a', 'OrderCreated', 'system', 'order', 'a0000009-0000-4000-8000-000000000001');
insert into public.agent_actions (shop_id, agent, action_type, target_type, autonomy, state) values
  ('a0000000-0000-4000-8000-00000000000a', 'supervisor', 'validate_order', 'order', 'automatic', 'executed'),
  ('b0000000-0000-4000-8000-00000000000b', 'supervisor', 'validate_order', 'order', 'automatic', 'executed');
insert into public.customers (id, shop_id, name, wa_id) values ('a0000003-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'Cliente A', '212600000001');

-- Constraints (as postgres)
select throws_ok($$insert into public.whatsapp_channels (shop_id, phone_number_id) values ('b0000000-0000-4000-8000-00000000000b', '111')$$, '23505', null, 'a phone number id belongs to one shop only');
select throws_ok($$insert into public.whatsapp_channels (shop_id, phone_number_id, display_phone) values ('b0000000-0000-4000-8000-00000000000b', '222', '0600000000')$$, '23514', null, 'the displayed number is E.164');
select lives_ok($$insert into public.whatsapp_webhook_events (signature_valid, payload) values (false, '{"entry": []}')$$, 'a webhook of an unknown number is kept without a shop');
select throws_ok($$insert into public.domain_events (shop_id, type, actor, subject_type, subject_id) values ('a0000000-0000-4000-8000-00000000000a', 'X', 'robot', 'order', gen_random_uuid())$$, '22P02', null, 'an event has a known author');
select throws_ok($$insert into public.agent_actions (shop_id, agent, action_type, target_type, autonomy, state, undoable_until) values ('a0000000-0000-4000-8000-00000000000a', 'supervisor', 'x', 'order', 'proposal', 'proposed', now())$$, '23514', null, 'only an executed action can be undone');
select is((select seq from public.domain_events where shop_id = 'a0000000-0000-4000-8000-00000000000a') is not null, true, 'events are ordered by seq');

-- Order version
insert into public.orders (id, shop_id, customer_id, subtotal_dh, total_dh) values
  ('a0000009-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-00000000000a', 'a0000003-0000-4000-8000-000000000001', 100, 100);
select is((select version from public.orders where id = 'a0000009-0000-4000-8000-000000000001'), 1, 'a new order is at version 1');
update public.orders set note = 'x' where id = 'a0000009-0000-4000-8000-000000000001';
select is((select version from public.orders where id = 'a0000009-0000-4000-8000-000000000001'), 2, 'an update bumps the version');
create function pg_temp.change_at(v int) returns int language sql as $f$
  with u as (update public.orders set status = 'to_validate', city_name = 'Agadir' where id = 'a0000009-0000-4000-8000-000000000001' and version = v returning 1)
  select count(*)::int from u
$f$;
select is(pg_temp.change_at(1), 0, 'a change made from a stale version updates nothing');
select is(pg_temp.change_at(2), 1, 'a change made from the current version succeeds');

select is((select count(*)::int from public.conversations where last_customer_message_at is null and id in (select conversation_id from public.messages where sender = 'customer')), 0, 'the demo conversations know when the customer last wrote');

-- Owner of A: reads the action log, nothing else of the new tables
create function pg_temp.become(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
select pg_temp.become('a1111111-1111-4111-8111-111111111111');
select is((select count(*)::int from public.agent_actions), 1, 'owner A reads the actions of A only');
select throws_ok($$select 1 from public.whatsapp_channels$$, '42501', null, 'the app cannot read the WhatsApp channels');
select throws_ok($$select 1 from public.whatsapp_webhook_events$$, '42501', null, 'the app cannot read raw webhooks');
select throws_ok($$select 1 from public.domain_events$$, '42501', null, 'the app cannot read the outbox');
select throws_ok($$insert into public.agent_actions (shop_id, agent, action_type, target_type, autonomy) values ('a0000000-0000-4000-8000-00000000000a', 'supervisor', 'x', 'order', 'automatic')$$, '42501', null, 'the app cannot write the action log');
select throws_ok($$update public.orders set version = 99 where id = 'a0000009-0000-4000-8000-000000000001'$$, '42501', null, 'the app cannot write orders (nor the version)');

-- Agent of A: no access to the action log
reset role;
select pg_temp.become('a2222222-2222-4222-8222-222222222222');
select is((select count(*)::int from public.agent_actions), 0, 'an agent member does not see the action log');

-- Owner of B
reset role;
select pg_temp.become('b1111111-1111-4111-8111-111111111111');
select is((select count(*)::int from public.agent_actions), 1, 'owner B reads only B''s actions');

-- Anon
reset role;
set local role anon;
select throws_ok($$select 1 from public.agent_actions$$, '42501', null, 'anon cannot read the action log');

-- The API (service_role)
reset role;
set local role service_role;
select is((select count(*)::int from public.whatsapp_webhook_events where payload in ('{}', '{"entry": []}')), 2, 'the API reads the raw webhooks');
select lives_ok($$update public.domain_events set delivered_at = now()$$, 'the API marks events as delivered');
select * from finish();
rollback;
