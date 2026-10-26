-- A SECOND test catalog that is not jewelry: perfumes and small appliances (docs/11-generic-platform/plan.md, G8 ; phone scenario
-- docs/10-validation/phone-scenario-generic.md). Applied to the blank shop AFTER tools/db/reset-blank.sh:
--   docker exec -i $(docker ps --filter name=supabase_db_ --format '{{.Names}}' | head -1) psql -U postgres -v ON_ERROR_STOP=1 < tools/validation/catalog-test-generic.sql
-- Covers products with 0, 1 and 2 options, an out-of-stock variant, a pack, an offer, no photo at all.
do $$
declare
  s uuid := (select id from public.shops order by created_at limit 1);
  c_parf uuid := gen_random_uuid(); c_elec uuid := gen_random_uuid(); c_soin uuid := gen_random_uuid();
  oud uuid := gen_random_uuid(); rose uuid := gen_random_uuid(); bouil uuid := gen_random_uuid(); mixeur uuid := gen_random_uuid();
  fer uuid := gen_random_uuid(); creme uuid := gen_random_uuid(); savon uuid := gen_random_uuid(); diff uuid := gen_random_uuid();
  duo uuid := gen_random_uuid();
begin
  if s is null then raise exception 'no shop: run tools/db/reset-blank.sh first'; end if;
  if exists (select 1 from public.products where shop_id = s) then raise exception 'the catalog is not empty'; end if;

  insert into public.categories (id, shop_id, name, description, sort_order) values
    (c_parf, s, 'Parfums', 'Eaux de parfum pour femme et homme', 1),
    (c_elec, s, 'Petit électroménager', 'Appareils de cuisine et de maison', 2),
    (c_soin, s, 'Soins et maison', 'Soins du corps et parfums d''intérieur', 3);

  insert into public.products (id, shop_id, category_id, option1_name, option2_name, name, description, price_dh, best_seller, alt_names, selling_points, sort_order) values
    (oud, s, c_parf, 'Contenance', null, 'Parfum Oud Royal', 'Eau de parfum boisée et ambrée, tenue longue durée.', 290, true, array['oud', 'عود', 'parfum oud'], array['Tenue 8 à 10 heures', 'Flacon en verre'], 1),
    (rose, s, c_parf, 'Contenance', 'Version', 'Parfum Rose Blanche', 'Eau de parfum florale et poudrée.', 240, false, array['rose', 'وردة', 'parfum rose'], array['Fleur de rose et musc blanc'], 2),
    (bouil, s, c_elec, null, null, 'Bouilloire Inox 1,7 L', 'Bouilloire électrique en inox, arrêt automatique.', 249, false, array['bouilloire', 'غلاية', 'kettle'], array['Arrêt automatique', 'Garantie 1 an'], 3),
    (mixeur, s, c_elec, 'Couleur', null, 'Mixeur Plongeant 600 W', 'Mixeur plongeant 600 W avec bol doseur.', 329, true, array['mixeur', 'mixer', 'خلاط'], array['600 W', 'Garantie 1 an'], 4),
    (fer, s, c_elec, null, null, 'Fer à Repasser Vapeur', 'Fer vapeur 2200 W, semelle anti-adhésive.', 279, false, array['fer', 'مكواة'], array['2200 W', 'Garantie 1 an'], 5),
    (creme, s, c_soin, 'Contenance', null, 'Crème Mains Karité', 'Crème nourrissante au beurre de karité.', 59, false, array['crème', 'karité', 'كريم'], array['Karité naturel'], 6),
    (savon, s, c_soin, null, null, 'Savon Noir Beldi', 'Savon noir traditionnel, hammam.', 39, false, array['savon noir', 'beldi', 'صابون'], array['Fabrication traditionnelle'], 7),
    (diff, s, c_soin, 'Parfum', null, 'Diffuseur Bâtonnets', 'Diffuseur de parfum d''intérieur à bâtonnets.', 149, false, array['diffuseur'], array['Dure environ 2 mois'], 8);

  insert into public.variants (shop_id, product_id, option1, option2, stock) values
    (s, oud, '50 ml', null, 8), (s, oud, '100 ml', null, 0),
    (s, rose, '50 ml', 'Femme', 5), (s, rose, '100 ml', 'Femme', 3),
    (s, bouil, null, null, 12),
    (s, mixeur, 'Noir', null, 6), (s, mixeur, 'Rouge', null, 0),
    (s, fer, null, null, 4),
    (s, creme, '75 ml', null, 20), (s, creme, '150 ml', null, 15),
    (s, savon, null, null, 30),
    (s, diff, 'Ambre', null, 7), (s, diff, 'Vanille', null, 9);

  insert into public.packs (id, shop_id, name, composition, price_dh, sort_order) values
    (duo, s, 'Pack Hammam', 'Savon Noir Beldi + Crème Mains Karité 75 ml', 85, 1);
  insert into public.pack_items (pack_id, product_id, shop_id, quantity) values (duo, savon, s, 1), (duo, creme, s, 1);

  insert into public.offers (shop_id, name, kind, starts_on, ends_on, min_quantity, active) values
    (s, 'Livraison offerte dès 2 articles', 'free_shipping', current_date, current_date + 30, 2, true);

  insert into public.cities (shop_id, name, alt_names, fee_dh, delivery_hours, served, sort_order) values
    (s, 'Agadir', array['agadir', 'gadir', 'أكادير'], 19, 24, true, 1),
    (s, 'Casablanca', array['casa', 'dar lbida', 'الدار البيضاء'], 35, 48, true, 2),
    (s, 'Oujda', array['oujda', 'وجدة'], 0, 72, false, 3);

  insert into public.couriers (shop_id, name, contact_name, phone, served_cities, active, sort_order) values
    (s, 'Rapide Souss', 'Youssef Amrani', '+212661248810', array['Agadir'], true, 1),
    (s, 'Colis Atlas', 'Hamid Bennani', '+212670553192', array['Casablanca'], true, 2);

  update public.shop_settings set store_kind = 'Parfums et petit électroménager',
    store_profile = 'Boutique en ligne de parfums, d''électroménager de cuisine et de produits de soin, pour toute la famille. Livraison partout au Maroc, paiement à la livraison.',
    ai_instructions = 'Quand une cliente hésite entre deux parfums, propose toujours la plus petite contenance pour essayer. Pour l''électroménager, rappelle la garantie d''un an.',
    ai_tone = 'mirror', use_emojis = false, ai_paused = false, parcel_opening_allowed = true,
    quiet_hours_enabled = false, fallback_minutes = 15, monthly_budget_dh = 300,
    quality_sheet = 'Parfums : eaux de parfum, tenue 8 à 10 heures. Électroménager : garantie 1 an contre les défauts de fabrication. Produits de soin : fabrication traditionnelle.',
    return_policy = 'Échange possible sous 7 jours si le produit n''a pas été ouvert ni utilisé.'
  where shop_id = s;
end $$;
