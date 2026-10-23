-- The supervisor's rules and findings. Everything is rolled back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

insert into auth.users (instance_id, id, aud, role, email, encrypted_password, created_at, updated_at) values
  ('00000000-0000-0000-0000-000000000000', 'a1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-a@test.local', 'x', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'a2222222-2222-4222-8222-222222222222', 'authenticated', 'authenticated', 'agent-a@test.local', 'x', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'b1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-b@test.local', 'x', now(), now());
insert into public.shops (id, name) values ('a0000000-0000-4000-8000-00000000000a', 'Shop A'), ('b0000000-0000-4000-8000-00000000000b', 'Shop B');
insert into public.shop_members (shop_id, user_id, role) values
  ('a0000000-0000-4000-8000-00000000000a', 'a1111111-1111-4111-8111-111111111111', 'owner'),
  ('a0000000-0000-4000-8000-00000000000a', 'a2222222-2222-4222-8222-222222222222', 'agent'),
  ('b0000000-0000-4000-8000-00000000000b', 'b1111111-1111-4111-8111-111111111111', 'owner');
insert into public.agent_findings (shop_id, kind, severity, target_type, target_id, title) values
  ('a0000000-0000-4000-8000-00000000000a', 'order_risk', 'alert', 'order', 'a0000009-0000-4000-8000-000000000001', 'Commande à vérifier');

select is((select count(*)::int from public.agent_policies where shop_id = 'a0000000-0000-4000-8000-00000000000a'), 2, 'a new shop gets its two rules');
select is((select autonomy::text from public.agent_policies where shop_id = 'a0000000-0000-4000-8000-00000000000a' and action_type = 'validate_order'), 'proposal', 'every rule starts at proposal');
select is((select max_amount_dh from public.agent_policies where shop_id = 'a0000000-0000-4000-8000-00000000000a' and action_type = 'validate_order'), 150.00::numeric, 'S-01: 150 DH');
select is((select daily_limit from public.agent_policies where shop_id = 'a0000000-0000-4000-8000-00000000000a' and action_type = 'follow_up_customer'), 5::smallint, 'S-02: 5 follow-ups a day');
select throws_ok($$insert into public.agent_findings (shop_id, kind, target_type, target_id, title) values ('a0000000-0000-4000-8000-00000000000a', 'gossip', 'order', gen_random_uuid(), 'x')$$, '23514', null, 'a finding has a known kind');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a1111111-1111-4111-8111-111111111111","role":"authenticated"}', true);
select is((select count(*)::int from public.agent_findings), 1, 'the owner reads the findings of her shop');
select lives_ok($$update public.agent_policies set autonomy = 'automatic_notify' where action_type = 'validate_order'$$, 'the owner edits a rule');
select throws_ok($$insert into public.agent_findings (shop_id, kind, target_type, target_id, title) values ('a0000000-0000-4000-8000-00000000000a', 'order_risk', 'order', gen_random_uuid(), 'forged')$$, '42501', null, 'the app cannot write a finding');
select set_config('request.jwt.claims', '{"sub":"a2222222-2222-4222-8222-222222222222","role":"authenticated"}', true);
select is((select count(*)::int from public.agent_findings), 0, 'an agent does not read the findings');
select set_config('request.jwt.claims', '{"sub":"b1111111-1111-4111-8111-111111111111","role":"authenticated"}', true);
select is((select count(*)::int from public.agent_policies where shop_id = 'a0000000-0000-4000-8000-00000000000a'), 0, 'another shop sees nothing');

select * from finish();
rollback;
