-- Files (photos and videos of the jewels) and live updates.

-- ---------------------------------------------------------------------------------------------------------------------
-- Storage: two private buckets; the first folder of a path is the shop id (`<shop_id>/<product_id>/photo.jpg`).
--   product-media  photos and videos of the jewels, put there by the seller from the app;
--   chat-media     voice notes, photos and videos the customers send, put there by the API; the app only reads.
-- ---------------------------------------------------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-media', 'product-media', false, 52428800, array['image/jpeg', 'image/png', 'image/webp', 'video/mp4'])
on conflict (id) do nothing;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-media', 'chat-media', false, 26214400, array['audio/ogg', 'audio/mpeg', 'audio/mp4', 'audio/aac', 'image/jpeg', 'image/png', 'image/webp', 'video/mp4'])
on conflict (id) do nothing;

-- Members read their shop's files; owners and admins add, replace and remove them.
create policy product_media_select on storage.objects for select to authenticated
  using (bucket_id = 'product-media' and (storage.foldername(name))[1] in (select s::text from app.member_shops() s));
create policy product_media_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'product-media' and (storage.foldername(name))[1] in (select s::text from app.admin_shops() s));
create policy product_media_update on storage.objects for update to authenticated
  using (bucket_id = 'product-media' and (storage.foldername(name))[1] in (select s::text from app.admin_shops() s))
  with check (bucket_id = 'product-media' and (storage.foldername(name))[1] in (select s::text from app.admin_shops() s));
create policy product_media_delete on storage.objects for delete to authenticated
  using (bucket_id = 'product-media' and (storage.foldername(name))[1] in (select s::text from app.admin_shops() s));

create policy chat_media_select on storage.objects for select to authenticated
  using (bucket_id = 'chat-media' and (storage.foldername(name))[1] in (select s::text from app.member_shops() s));

-- ---------------------------------------------------------------------------------------------------------------------
-- Realtime: the tables the app watches. Changes reach a user only for rows their policies let them read.
-- ---------------------------------------------------------------------------------------------------------------------

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    -- Every table a live screen reads, including the small ones the API writes (a row written by the API reaches the app).
    alter publication supabase_realtime add table
      public.conversations, public.messages, public.orders, public.order_events, public.customers,
      public.escalations, public.human_requests, public.activity_events, public.shop_settings,
      public.products, public.variants, public.packs, public.offers, public.ads, public.cities, public.couriers,
      public.knowledge_entries, public.banned_phrases, public.daily_stats, public.shop_metrics;
  end if;
end
$$;
