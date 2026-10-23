-- The app follows the lines of an order and the jewels of a pack live. A table the app listens to but that is not in the
-- publication makes the whole realtime subscription fail, so every table the app watches must be listed.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.order_items, public.pack_items;
  end if;
end
$$;
