-- Generic catalog: categories per shop, up to two options per product, order lines that keep their label.
-- The conversion of the jewel data is checked on the demo data (seed), the rules on fixtures rolled back with the transaction.
begin;
create extension if not exists pgtap with schema extensions;
select plan(21);

-- ---------------------------------------------------------------------------------------------------------------------
-- The demo shop, converted: one category per jewel type, options « Finition » and « Taille », labels on the order lines
-- ---------------------------------------------------------------------------------------------------------------------
select is((select count(*)::int from public.categories), 6, 'the demo shop has 6 categories');
select is((select count(*)::int from public.products where category_id is null), 0, 'every product has a category');
select is((select c.name from public.products p join public.categories c on c.id = p.category_id where p.name = 'Bague Soleil'), 'Bagues', '« Bague Soleil » is in « Bagues »');
select is((select option1_name from public.products where name = 'Bague Soleil'), 'Finition', 'its first option is « Finition »');
select is((select option2_name from public.products where name = 'Bague Soleil'), 'Taille', 'its second option is « Taille »');
select is((select count(*)::int from public.order_items where variant_label = ''), (select count(*)::int from public.order_items where variant_id is null and pack_id is null) , 'every order line of a variant has its label');
select is((select count(*)::int from public.order_items), 32, 'the 32 order lines are kept');
select is((select count(*)::int from public.messages where kind = 'image' and sender = 'ai' and variant_id is null), 0, 'every photo sent by the AI points at a variant');
select is(app.variant_label('Doré', '54'), 'Doré · 54', 'a label joins the two options');
select is(app.variant_label(null, null), '', 'a product without option has an empty label');

-- ---------------------------------------------------------------------------------------------------------------------
-- Rules, on a scratch shop
-- ---------------------------------------------------------------------------------------------------------------------
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, created_at, updated_at) values
  ('00000000-0000-0000-0000-000000000000', 'c1111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'owner-c@test.local', 'x', now(), now());
insert into public.shops (id, name) values ('c0000000-0000-4000-8000-00000000000c', 'Shop C');
insert into public.shop_members (shop_id, user_id, role) values ('c0000000-0000-4000-8000-00000000000c', 'c1111111-1111-4111-8111-111111111111', 'owner');
insert into public.categories (id, shop_id, name) values ('c0000004-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-00000000000c', 'Parfums');
insert into public.products (id, shop_id, name, category_id, price_dh, option1_name) values
  ('c0000001-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-00000000000c', 'Eau de rose', 'c0000004-0000-4000-8000-000000000001', 250, 'Contenance');
insert into public.variants (id, shop_id, product_id, option1, stock) values
  ('c0000002-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-00000000000c', 'c0000001-0000-4000-8000-000000000001', '50 ml', 3);

select throws_ok($$insert into public.categories (shop_id, name) values ('c0000000-0000-4000-8000-00000000000c', 'Parfums')$$, '23505', null, 'a category name is unique in a shop');
select throws_ok($$insert into public.categories (shop_id, name) values ('c0000000-0000-4000-8000-00000000000c', '  ')$$, '23514', null, 'a blank category name is refused');
select throws_ok($$delete from public.categories where id = 'c0000004-0000-4000-8000-000000000001'$$, '23503', null, 'a category with products cannot be deleted');
select is((select sort_order from public.categories where id = 'c0000004-0000-4000-8000-000000000001'), 1, 'the first category gets position 1');
select throws_ok($$insert into public.variants (shop_id, product_id, option1) values ('c0000000-0000-4000-8000-00000000000c', 'c0000001-0000-4000-8000-000000000001', '50 ml')$$, '23505', null, 'two variants of a product cannot share their options');
select throws_ok($$insert into public.products (shop_id, name, category_id, price_dh, option2_name) values ('c0000000-0000-4000-8000-00000000000c', 'X', 'c0000004-0000-4000-8000-000000000001', 1, 'Taille')$$, '23514', null, 'a second option needs a first one');
select throws_ok($$insert into public.products (shop_id, name, category_id, price_dh) values ('c0000000-0000-4000-8000-00000000000c', 'X', 'a0000004-0000-4000-8000-000000000001', 1)$$, '23503', null, 'a product cannot use the category of another shop');

select throws_ok($$insert into public.variants (shop_id, product_id, option2) values ('c0000000-0000-4000-8000-00000000000c', 'c0000001-0000-4000-8000-000000000001', '100 ml')$$, '23514', null, 'a variant cannot have a second value without a first one');
insert into public.products (id, shop_id, name, category_id, price_dh) values
  ('c0000001-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-00000000000c', 'Savon', 'c0000004-0000-4000-8000-000000000001', 30);
select throws_ok($$insert into public.ads (shop_id, name, network, format, launched_on, product_id, variant_id) values ('c0000000-0000-4000-8000-00000000000c', 'Pub', 'facebook', 'reel', current_date, 'c0000001-0000-4000-8000-000000000002', 'c0000002-0000-4000-8000-000000000001')$$, '23503', null, 'the variant of an ad belongs to the ad''s product');

-- A category with no product can be deleted.
insert into public.categories (id, shop_id, name) values ('c0000004-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-00000000000c', 'Vide');
select lives_ok($$delete from public.categories where id = 'c0000004-0000-4000-8000-000000000002'$$, 'an empty category can be deleted');

-- Instructions of the AI are stamped when they change.
update public.shop_settings set ai_instructions = 'Sois brève.' where shop_id = 'c0000000-0000-4000-8000-00000000000c';
select isnt((select ai_instructions_updated_at from public.shop_settings where shop_id = 'c0000000-0000-4000-8000-00000000000c'), null, 'the instructions carry the date of their last change');

select * from finish();
rollback;
