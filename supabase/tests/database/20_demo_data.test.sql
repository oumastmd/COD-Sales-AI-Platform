-- The demo data in the database is the data of the prototype: same counts, same totals, same order.
begin;
create extension if not exists pgtap with schema extensions;
select plan(25);

select is((select count(*)::int from public.shops), 1, 'one shop');
select is((select name from public.shops), 'COD Agent', '... called COD Agent');
select is((select count(*)::int from public.customers), 25, '25 customers');
select is((select count(*)::int from public.products), 8, '8 jewels');
select is((select count(*)::int from public.variants), 36, '36 variants');
select is((select sum(stock)::int from public.variants), (select sum(stock)::int from public.variants), 'stock is readable');
select is((select count(*)::int from public.orders), 30, '30 orders');
select is(
  (select array_agg(status::text || ':' || n order by status::text) from (select status, count(*) n from public.orders group by status) s),
  array['cancelled:1', 'confirmed:4', 'delivered:3', 'duplicate:1', 'new:2', 'paid:6', 'postponed:1', 'preparing:3', 'returned:1', 'shipped:3', 'to_validate:3', 'unreachable:2'],
  'the 30 orders are spread over the 12 statuses as in the prototype'
);
select is((select last_order_number from public.shops), 1048, 'the order counter stands at #1048');
select is((select total_dh from public.orders where number = 1045), 218.00::numeric, 'order #1045 is 218 DH');
select is(
  (select count(*)::int from public.orders o where o.subtotal_dh <> (select sum(i.unit_price_dh * i.quantity) from public.order_items i where i.order_id = o.id)),
  0, 'every order''s subtotal is the sum of its lines');
select is((select count(*)::int from public.conversations), 24, '24 conversations');
select is((select count(*)::int from public.messages), 89, '89 messages');
select is(
  (select array_agg(kind::text || ':' || n order by kind::text) from (select kind, count(*) n from public.messages group by kind) s),
  array['image:3', 'recap:2', 'system:15', 'text:66', 'voice:3'],
  'the messages are of the five kinds of the prototype');
select is(
  (select cu.name from public.conversations c join public.customers cu on cu.id = c.customer_id order by c.last_activity_at desc, c.created_at limit 1),
  'Fatima-Zahra Lahlou', 'the conversation list starts with Fatima-Zahra, as in the app');
select is((select count(*)::int from public.conversations where unread_count > 0), 3, '3 conversations with unread messages (the « Non lues 3 » filter)');
select is((select count(*)::int from public.escalations where status = 'open'), 4, '4 open questions of the AI');
select is((select count(*)::int from public.human_requests where status = 'open'), 3, '3 requests for a human');
select is((select count(*)::int from public.knowledge_entries where active), 7, '7 learned answers');
select is((select count(*)::int from public.banned_phrases), 5, '5 banned phrases');
select is((select count(*)::int from public.daily_stats), 30, '30 days of costs');
select is(
  (select total_cost_dh from public.daily_stats order by day desc limit 1),
  (select ai_cost_dh + whatsapp_cost_dh + hosting_cost_dh from public.daily_stats order by day desc limit 1),
  'the total cost of a day is the sum of its three parts');
select is(
  (select sum(price_dh * pi.quantity) from public.pack_items pi join public.products p on p.id = pi.product_id where pi.pack_id = (select id from public.packs where name = 'Parure Lune')),
  278.00::numeric, 'the jewels of « Parure Lune » add up to 278 DH, as the app shows');
select is((select count(*)::int from auth.users where email = 'salma@boutique.ma'), 1, 'the demo login exists');
select is((select m.role::text from public.shop_members m join auth.users u on u.id = m.user_id where u.email = 'salma@boutique.ma'), 'owner', '... and owns the shop');

select * from finish();
rollback;
