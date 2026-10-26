-- A small, known catalog for the phone scenario (docs/10-validation/phone-scenario.md). Applied to the blank shop AFTER
-- tools/db/reset-blank.sh:  docker exec -i $(docker ps --filter name=supabase_db_ --format '{{.Names}}' | head -1) psql -U postgres -v ON_ERROR_STOP=1 < tools/validation/catalog-test.sql
-- Prices, stock, cities and rules below are what the phone scenario expects: change one, change the other.
do $$
declare
  s uuid := (select id from public.shops order by created_at limit 1);
  c_bagues uuid := gen_random_uuid(); c_colliers uuid := gen_random_uuid(); c_bracelets uuid := gen_random_uuid(); c_boucles uuid := gen_random_uuid();
  bague uuid := gen_random_uuid(); collier uuid := gen_random_uuid(); bracelet uuid := gen_random_uuid(); boucles uuid := gen_random_uuid();
  duo uuid := gen_random_uuid(); parure uuid := gen_random_uuid();
begin
  if s is null then raise exception 'no shop: run tools/db/reset-blank.sh first'; end if;
  if exists (select 1 from public.products where shop_id = s) then raise exception 'the catalog is not empty'; end if;

  insert into public.categories (id, shop_id, name, description, sort_order) values
    (c_bagues, s, 'Bagues', 'Bagues fines en acier inoxydable plaqué', 1),
    (c_colliers, s, 'Colliers', 'Colliers et chaînes', 2),
    (c_bracelets, s, 'Bracelets', 'Bracelets et chaînes de poignet', 3),
    (c_boucles, s, 'Boucles d''oreilles', 'Boucles et créoles', 4);

  insert into public.products (id, shop_id, category_id, option1_name, option2_name, name, description, price_dh, best_seller, alt_names, selling_points, sort_order) values
    (bague, s, c_bagues, 'Finition', 'Taille', 'Bague Soleil', 'Anneau fin surmonté d’un soleil ciselé. Se porte seul ou avec d’autres bagues.', 129, true, array['khatem chams', 'bague soleil', 'خاتم الشمس', 'khatem'], array['Acier inoxydable plaqué', 'Motif soleil ciselé'], 1),
    (collier, s, c_colliers, 'Finition', 'Longueur', 'Collier Étoile', 'Chaîne fine et pendentif étoile.', 159, false, array['sansla', 'collier', 'سلسلة'], array['Pendentif étoile', 'Fermoir mousqueton'], 2),
    (bracelet, s, c_bracelets, 'Finition', 'Taille', 'Bracelet Chaîne Fine', 'Chaîne fine ajustable, très légère.', 99, false, array['dmalij', 'bracelet', 'دمليج'], array['Ajustable', 'Très léger'], 3),
    (boucles, s, c_boucles, 'Finition', null, 'Boucles Perle', 'Petites boucles d’oreilles ornées d’une perle.', 119, false, array['boucles', 'khorsa', 'خرص'], array['Perle d’eau douce', 'Légères'], 4);

  insert into public.variants (shop_id, product_id, option1, option2, stock) values
    (s, bague, 'Doré', '54', 5), (s, bague, 'Doré', '56', 3), (s, bague, 'Argenté', '54', 0),
    (s, collier, 'Doré', '45 cm', 4), (s, collier, 'Argenté', '45 cm', 2),
    (s, bracelet, 'Doré', 'Ajustable', 6),
    (s, boucles, 'Doré', null, 5);

  insert into public.packs (id, shop_id, name, composition, price_dh, sort_order) values
    (duo, s, 'Duo Soleil', '2 Bagues Soleil (tailles au choix)', 219, 1),
    (parure, s, 'Parure Lune', 'Collier Étoile + Boucles Perle', 249, 2);
  insert into public.pack_items (pack_id, product_id, shop_id, quantity) values (duo, bague, s, 2), (parure, collier, s, 1), (parure, boucles, s, 1);

  insert into public.cities (shop_id, name, alt_names, fee_dh, delivery_hours, served, sort_order) values
    (s, 'Agadir', array['agadir', 'gadir', 'أكادير'], 19, 24, true, 1),
    (s, 'Casablanca', array['casa', 'dar lbida', 'الدار البيضاء'], 35, 48, true, 2),
    (s, 'Marrakech', array['mraksh', 'marrakch', 'مراكش'], 30, 48, true, 3),
    (s, 'Oujda', array['oujda', 'وجدة'], 0, 72, false, 4);

  insert into public.couriers (shop_id, name, contact_name, phone, served_cities, active, sort_order) values
    (s, 'Rapide Souss', 'Youssef Amrani', '+212661248810', array['Agadir'], true, 1),
    (s, 'Colis Atlas', 'Hamid Bennani', '+212670553192', array['Casablanca', 'Marrakech'], true, 2);

  update public.shop_settings set store_kind = 'Bijoux fantaisie', store_profile = 'Boutique en ligne de bijoux fantaisie en acier inoxydable plaqué or ou argent, pour femmes. Livraison partout au Maroc, paiement à la livraison.', ai_tone = 'mirror', use_emojis = false, ai_paused = false, parcel_opening_allowed = true,
    quiet_hours_enabled = false, fallback_minutes = 15, monthly_budget_dh = 300,
    quality_sheet = 'Bijoux en acier inoxydable, plaqué or (doré) ou finition argentée. Couleur garantie 6 mois en usage normal. Éviter l’eau, le parfum et la crème.',
    return_policy = 'Échange possible sous 7 jours si le bijou n’a pas été porté.'
  where shop_id = s;
  insert into public.banned_phrases (shop_id, phrase) values (s, 'or massif');
end $$;
