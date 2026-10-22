-- Delivery: the table of cities (the only source of delivery fees for the AI) and the couriers.

create table public.cities (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 80),
  -- Spellings customers use (`casa`, `dar lbida`, `الدار البيضاء`): how the AI recognises the city.
  alt_names text[] not null default '{}' check (cardinality(alt_names) <= 20),
  fee_dh numeric(10, 2) not null default 0 check (fee_dh >= 0),
  delivery_hours smallint not null check (delivery_hours > 0),
  served boolean not null default true,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id)
);
comment on table public.cities is 'Delivery table. A city that is not here is never quoted: the AI asks the seller instead.';
create unique index cities_shop_name_key on public.cities (shop_id, lower(name));
create index cities_shop_sort_idx on public.cities (shop_id, sort_order);
create trigger cities_touch_updated_at before update on public.cities for each row execute function app.touch_updated_at();
create trigger cities_sort_order before insert on public.cities for each row execute function app.assign_sort_order('bottom');

create table public.couriers (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 80),
  contact_name text not null default '' check (char_length(contact_name) <= 80),
  -- Normalised: `+212661248810`.
  phone text check (phone ~ '^\+212[5-7][0-9]{8}$'),
  -- Cities the courier covers, as written (a courier may cover a city that is not in the delivery table).
  served_cities text[] not null default '{}' check (cardinality(served_cities) <= 100),
  active boolean not null default true,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id)
);
comment on table public.couriers is 'Delivery companies. Orders are handed to one of them; confirmed orders are exported to it.';
create index couriers_shop_sort_idx on public.couriers (shop_id, sort_order);
create trigger couriers_touch_updated_at before update on public.couriers for each row execute function app.touch_updated_at();
create trigger couriers_sort_order before insert on public.couriers for each row execute function app.assign_sort_order('bottom');

call app.secure_table('public.cities', 'edit');
call app.secure_table('public.couriers', 'edit');
