-- Catalog: jewels, their variants (finish + size, stock, photo), packs, the ads that bring customers in, and offers.
-- The seller edits the descriptive columns from the app; stock moves through adjust_stock() or the API, never by a raw write.

create type public.product_category as enum ('ring', 'necklace', 'bracelet', 'earrings', 'jewelry_set', 'bangle');
create type public.metal as enum ('gold', 'silver', 'rose');
create type public.ad_network as enum ('instagram', 'facebook');
create type public.ad_format as enum ('story', 'reel', 'post');
create type public.offer_kind as enum ('free_shipping', 'second_half_price', 'special_price');

comment on type public.metal is 'Finish of a jewel: gold (doré), silver (argenté), rose (or rose).';
comment on type public.offer_kind is 'free_shipping: delivery offered from min_quantity pieces; second_half_price: the 2nd piece at a discount; special_price: a jewel at a fixed price.';

-- New jewels and packs go to the top of the list, new cities and couriers to the bottom (when no position is given).
create function app.assign_sort_order() returns trigger
language plpgsql set search_path = ''
as $$
declare
  next_value integer;
begin
  if new.sort_order is null then
    if tg_argv[0] = 'top' then
      execute format('select coalesce(min(sort_order), 1) - 1 from %I.%I where shop_id = $1', tg_table_schema, tg_table_name) into next_value using new.shop_id;
    else
      execute format('select coalesce(max(sort_order), 0) + 1 from %I.%I where shop_id = $1', tg_table_schema, tg_table_name) into next_value using new.shop_id;
    end if;
    new.sort_order := next_value;
  end if;
  return new;
end
$$;

-- A Storage path belongs to the shop of the row: its first folder is the shop id, and it cannot climb out of it.
create function app.path_in_shop(path text, shop uuid) returns boolean
language sql immutable parallel safe set search_path = ''
as $$
  select path is null or (starts_with(path, shop::text || '/') and position('..' in path) = 0)
$$;
-- Used by CHECK constraints, which run with the rights of the user who writes the row.
revoke all on function app.path_in_shop(text, uuid) from public;
grant execute on function app.path_in_shop(text, uuid) to authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------------------------
-- Jewels and variants
-- ---------------------------------------------------------------------------------------------------------------------

create table public.products (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  category public.product_category not null,
  description text not null default '' check (char_length(description) <= 2000),
  price_dh numeric(10, 2) not null check (price_dh >= 0),
  best_seller boolean not null default false,
  -- Other names customers use (darija, Arabic, French), matched by the AI.
  alt_names text[] not null default '{}' check (cardinality(alt_names) <= 20),
  -- Selling points shown on the jewel's page.
  selling_points text[] not null default '{}' check (cardinality(selling_points) <= 10),
  -- Video carried by the jewel (Storage path `<shop_id>/...`) and its length.
  video_path text,
  video_seconds integer check (video_seconds > 0),
  active boolean not null default true,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  constraint products_video_path_check check (app.path_in_shop(video_path, shop_id))
);
comment on table public.products is 'Jewels sold by the shop (fewer than 50): the whole catalog fits in the AI prompt.';
create index products_shop_sort_idx on public.products (shop_id, sort_order);
create trigger products_touch_updated_at before update on public.products for each row execute function app.touch_updated_at();
create trigger products_sort_order before insert on public.products for each row execute function app.assign_sort_order('top');

create table public.variants (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  product_id uuid not null,
  metal public.metal not null,
  -- Ring size (`52`) or chain length (`40 cm`); null for a one-size jewel.
  size_label text check (char_length(btrim(size_label)) > 0),
  stock integer not null default 0 check (stock >= 0),
  -- Real photo (Storage path `<shop_id>/...`). Without it the AI cannot send this variant to a customer.
  photo_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  unique nulls not distinct (product_id, shop_id, metal, size_label),
  constraint variants_photo_path_check check (app.path_in_shop(photo_path, shop_id)),
  constraint variants_product_fk foreign key (product_id, shop_id) references public.products (id, shop_id) on delete cascade
);
comment on table public.variants is 'One sellable combination of a jewel: a finish and, for rings and necklaces, a size. Stock changes through adjust_stock() or the API.';
create index variants_shop_idx on public.variants (shop_id);
create trigger variants_touch_updated_at before update on public.variants for each row execute function app.touch_updated_at();

-- The seller's stock stepper: a relative change, so it cannot undo what the API just took off the stock when an order is validated.
create function public.adjust_stock(p_variant uuid, p_delta integer) returns integer
language sql volatile security definer set search_path = ''
as $$
  update public.variants v
  set stock = greatest(0, v.stock + p_delta)
  where v.id = p_variant and v.shop_id = any ((select app.admin_shop_ids())::uuid[])
  returning v.stock
$$;
comment on function public.adjust_stock(uuid, integer) is 'Adds p_delta to the stock of a variant of the caller''s shop (never below 0) and returns the new stock. For the app; the API updates stock directly.';
revoke all on function public.adjust_stock(uuid, integer) from public, anon;
grant execute on function public.adjust_stock(uuid, integer) to authenticated;

-- ---------------------------------------------------------------------------------------------------------------------
-- Packs
-- ---------------------------------------------------------------------------------------------------------------------

create table public.packs (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  -- What is inside, as written under the name.
  composition text not null default '' check (char_length(composition) <= 300),
  price_dh numeric(10, 2) not null check (price_dh >= 0),
  -- Category whose drawing illustrates the pack.
  category public.product_category not null default 'jewelry_set',
  -- For the agreement of « vendus » / « vendues » in the app.
  masculine_name boolean not null default false,
  -- Counter kept by the backend; null for a pack created today.
  sold_this_month integer check (sold_this_month >= 0),
  active boolean not null default true,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id)
);
comment on table public.packs is 'Bundles of jewels sold together below the sum of their prices (the sum comes from pack_items and the jewels'' prices).';
create index packs_shop_sort_idx on public.packs (shop_id, sort_order);
create trigger packs_touch_updated_at before update on public.packs for each row execute function app.touch_updated_at();
create trigger packs_sort_order before insert on public.packs for each row execute function app.assign_sort_order('top');

create table public.pack_items (
  pack_id uuid not null,
  product_id uuid not null,
  shop_id uuid not null references public.shops (id) on delete cascade,
  quantity smallint not null default 1 check (quantity > 0),
  primary key (pack_id, product_id),
  constraint pack_items_pack_fk foreign key (pack_id, shop_id) references public.packs (id, shop_id) on delete cascade,
  -- A jewel used in a pack cannot be deleted before the pack is changed.
  constraint pack_items_product_fk foreign key (product_id, shop_id) references public.products (id, shop_id) on delete restrict
);
comment on table public.pack_items is 'The jewels of a pack, with their quantity.';
create index pack_items_shop_idx on public.pack_items (shop_id);
create index pack_items_product_idx on public.pack_items (product_id, shop_id);

-- ---------------------------------------------------------------------------------------------------------------------
-- Ads
-- ---------------------------------------------------------------------------------------------------------------------

create table public.ads (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- Identifier of the ad at Meta (the `referral` of a Click-to-WhatsApp message); null until known.
  external_id text,
  name text not null check (char_length(btrim(name)) > 0),
  network public.ad_network not null,
  format public.ad_format not null,
  launched_on date not null,
  -- The jewel (and finish) the ad shows: how the AI knows what the customer is talking about.
  product_id uuid,
  metal public.metal,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  unique (shop_id, external_id),
  constraint ads_product_fk foreign key (product_id, shop_id) references public.products (id, shop_id) on delete set null (product_id)
);
comment on table public.ads is 'Ads that bring customers in (Click-to-WhatsApp). Their conversations are free for a while.';
create index ads_product_idx on public.ads (product_id, shop_id);
create trigger ads_touch_updated_at before update on public.ads for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------------------------------------------------
-- Offers
-- ---------------------------------------------------------------------------------------------------------------------

create table public.offers (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) > 0),
  kind public.offer_kind not null,
  -- First and last day, inclusive.
  starts_on date not null,
  ends_on date not null,
  active boolean not null default true,
  -- free_shipping: pieces needed; second_half_price: pieces needed (2).
  min_quantity smallint check (min_quantity >= 1),
  -- second_half_price: discount on the second piece.
  discount_percent smallint check (discount_percent between 1 and 100),
  -- special_price: the jewel and its fixed price.
  special_price_dh numeric(10, 2) check (special_price_dh >= 0),
  target_product_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  constraint offers_dates_check check (ends_on >= starts_on),
  -- An active offer carries everything the server needs to compute with it (an unknown kind fails).
  constraint offers_complete_when_active check (
    not active or coalesce(
      case kind
        when 'free_shipping' then min_quantity is not null
        when 'second_half_price' then min_quantity is not null and discount_percent is not null
        when 'special_price' then special_price_dh is not null and target_product_id is not null
      end,
      false
    )
  ),
  constraint offers_target_product_fk foreign key (target_product_id, shop_id) references public.products (id, shop_id) on delete set null (target_product_id)
);
comment on table public.offers is 'Time-limited offers the AI can propose. Whether one is running today comes from its dates and its switch.';
create index offers_shop_dates_idx on public.offers (shop_id, starts_on, ends_on);
create index offers_target_product_idx on public.offers (target_product_id, shop_id);
create trigger offers_touch_updated_at before update on public.offers for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------------------------------------------------
-- Access: members read, owners and admins edit (columns the backend owns stay out of reach of the app)
-- ---------------------------------------------------------------------------------------------------------------------

call app.secure_table('public.products', 'edit', columns => array['name', 'category', 'description', 'price_dh', 'best_seller', 'alt_names', 'selling_points', 'video_path', 'video_seconds', 'active', 'sort_order']);
call app.secure_table('public.variants', 'edit', columns => array['product_id', 'metal', 'size_label', 'photo_path']);
call app.secure_table('public.packs', 'edit', columns => array['name', 'composition', 'price_dh', 'category', 'masculine_name', 'active', 'sort_order']);
call app.secure_table('public.pack_items', 'edit');
call app.secure_table('public.ads', 'edit', columns => array['external_id', 'name', 'network', 'format', 'launched_on', 'product_id', 'metal']);
call app.secure_table('public.offers', 'edit');
