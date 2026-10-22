-- Customers and orders: who buys, what, where it goes, and everything that happened to the order.
-- Orders change only through the API (validation, status, courier): the app reads them.

create type public.order_status as enum (
  'new', 'to_validate', 'confirmed', 'preparing', 'shipped', 'delivered', 'paid',
  'unreachable', 'postponed', 'cancelled', 'returned', 'duplicate'
);
comment on type public.order_status is
  'Normal path: new, to_validate, confirmed, preparing, shipped, delivered, paid. Exceptions: unreachable, postponed, cancelled, returned, duplicate.';

create type public.order_actor as enum ('ai', 'seller', 'courier', 'customer', 'system');

create type public.order_event_kind as enum (
  'created', 'validated', 'courier_assigned_preparing', 'picked_up', 'delivered', 'payment_collected',
  'note', 'duplicate_check', 'status_changed', 'courier_assigned', 'created_manually'
);

-- ---------------------------------------------------------------------------------------------------------------------
-- Customers
-- ---------------------------------------------------------------------------------------------------------------------

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  -- WhatsApp identifier (the digits of the number, as Meta sends them): the identity of the customer on this channel.
  wa_id text check (wa_id ~ '^[0-9]{8,15}$'),
  -- Phone number of the customer, E.164 (`+212661234567`). May be missing (the customer has not given it yet), foreign, or shared.
  -- The Moroccan rule for a delivery (06/07, F-CMD-02) is checked on the order, where the recipient's number lives.
  phone text check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  -- City as the customer wrote it. Free text: it may not be in the delivery table.
  city text check (char_length(city) <= 80),
  notes text not null default '' check (char_length(notes) <= 2000),
  -- Colour of the avatar (0 to 6), stable for a customer.
  avatar_hue smallint not null default 0 check (avatar_hue between 0 and 6),
  -- Set when the customer asked for their data to be erased (law 09-08): name, numbers and notes are then replaced.
  anonymized_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  unique (shop_id, wa_id),
  constraint customers_reachable_check check (anonymized_at is not null or wa_id is not null or phone is not null)
);
comment on table public.customers is 'People who write to the shop on WhatsApp. One conversation each. Created by the API from their first message.';
create index customers_shop_phone_idx on public.customers (shop_id, phone) where phone is not null;
create trigger customers_touch_updated_at before update on public.customers for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------------------------------------------------
-- Orders
-- ---------------------------------------------------------------------------------------------------------------------

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  -- Number shown to the seller (`#1045`), given in order by app.assign_order_number().
  number integer not null check (number > 0),
  customer_id uuid not null,
  status public.order_status not null default 'new',
  -- Who receives the parcel, as given in the conversation (the customer, or somebody else); Moroccan mobile or landline.
  recipient_name text check (char_length(recipient_name) <= 120),
  recipient_phone text check (recipient_phone ~ '^\+212[5-7][0-9]{8}$'),
  -- The delivery city: the row of the table when there is one, and its name as it was at the time of the order.
  city_id uuid,
  city_name text,
  address text check (char_length(address) <= 500),
  subtotal_dh numeric(10, 2) not null check (subtotal_dh >= 0),
  -- The offer applied and what it took off the subtotal (the free delivery of an offer shows as a fee of 0, not as a discount).
  offer_id uuid,
  discount_dh numeric(10, 2) not null default 0 check (discount_dh >= 0),
  delivery_fee_dh numeric(10, 2) not null default 0 check (delivery_fee_dh >= 0),
  total_dh numeric(10, 2) not null check (total_dh >= 0),
  courier_id uuid,
  ad_id uuid,
  -- Why the order is off the normal path (courier remark, cancellation reason, duplicate check...).
  note text not null default '' check (char_length(note) <= 1000),
  -- What the conversation cost so far (AI and WhatsApp), in dirhams.
  cost_dh numeric(10, 4) not null default 0 check (cost_dh >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  unique (shop_id, number),
  constraint orders_total_check check (total_dh = subtotal_dh - discount_dh + delivery_fee_dh),
  -- A draft (new), a duplicate or a cancelled order may lack its city; any other must know where it goes.
  constraint orders_city_check check (status in ('new', 'duplicate', 'cancelled') or city_name is not null),
  constraint orders_customer_fk foreign key (customer_id, shop_id) references public.customers (id, shop_id) on delete restrict,
  constraint orders_city_fk foreign key (city_id, shop_id) references public.cities (id, shop_id) on delete set null (city_id),
  constraint orders_offer_fk foreign key (offer_id, shop_id) references public.offers (id, shop_id) on delete set null (offer_id),
  constraint orders_courier_fk foreign key (courier_id, shop_id) references public.couriers (id, shop_id) on delete set null (courier_id),
  constraint orders_ad_fk foreign key (ad_id, shop_id) references public.ads (id, shop_id) on delete set null (ad_id)
);
comment on table public.orders is 'Orders. Totals are computed by the server, never by the AI: total = subtotal - discount + delivery fee.';
create index orders_shop_status_idx on public.orders (shop_id, status, created_at desc);
create index orders_shop_created_idx on public.orders (shop_id, created_at desc);
create index orders_customer_idx on public.orders (customer_id, shop_id);
create index orders_city_idx on public.orders (city_id, shop_id) where city_id is not null;
create index orders_offer_idx on public.orders (offer_id, shop_id) where offer_id is not null;
create index orders_courier_idx on public.orders (courier_id, shop_id) where courier_id is not null;
create index orders_ad_idx on public.orders (ad_id, shop_id) where ad_id is not null;
create trigger orders_touch_updated_at before update on public.orders for each row execute function app.touch_updated_at();

-- Gives the next number of the shop to an order that comes without one, and keeps the shop's counter ahead of the numbers used.
create function app.assign_order_number() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.number is null then
    update public.shops set last_order_number = last_order_number + 1 where id = new.shop_id returning last_order_number into new.number;
  else
    update public.shops set last_order_number = new.number where id = new.shop_id and last_order_number < new.number;
  end if;
  return new;
end
$$;

-- `number` is declared NOT NULL: the trigger fills it before the constraint is checked.
create trigger orders_assign_number before insert on public.orders for each row execute function app.assign_order_number();

create function app.keep_order_number() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.number is distinct from old.number then
    raise exception 'the number of an order never changes' using errcode = '55000';
  end if;
  return new;
end
$$;

create trigger orders_keep_number before update of number on public.orders for each row execute function app.keep_order_number();

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  order_id uuid not null,
  -- Position of the line in the order.
  position smallint not null default 0,
  -- The variant (or the pack) that was sold; the columns below keep what it was called and cost even if it is deleted later.
  variant_id uuid,
  pack_id uuid,
  product_id uuid,
  product_name text not null check (char_length(btrim(product_name)) > 0),
  metal public.metal,
  size_label text,
  quantity smallint not null default 1 check (quantity > 0),
  unit_price_dh numeric(10, 2) not null check (unit_price_dh >= 0),
  created_at timestamptz not null default now(),
  unique (id, shop_id),
  constraint order_items_one_target_check check (num_nonnulls(variant_id, pack_id) <= 1),
  constraint order_items_order_fk foreign key (order_id, shop_id) references public.orders (id, shop_id) on delete cascade,
  constraint order_items_variant_fk foreign key (variant_id, shop_id) references public.variants (id, shop_id) on delete set null (variant_id),
  constraint order_items_pack_fk foreign key (pack_id, shop_id) references public.packs (id, shop_id) on delete set null (pack_id),
  constraint order_items_product_fk foreign key (product_id, shop_id) references public.products (id, shop_id) on delete set null (product_id)
);
comment on table public.order_items is 'Lines of an order. Name, finish, size and unit price are copied at the time of the order.';
create index order_items_shop_idx on public.order_items (shop_id);
create index order_items_order_idx on public.order_items (order_id, shop_id, position);
create index order_items_variant_idx on public.order_items (variant_id, shop_id) where variant_id is not null;
create index order_items_pack_idx on public.order_items (pack_id, shop_id) where pack_id is not null;
create index order_items_product_idx on public.order_items (product_id, shop_id) where product_id is not null;

create table public.order_events (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  order_id uuid not null,
  actor public.order_actor not null,
  kind public.order_event_kind not null,
  created_at timestamptz not null default now(),
  -- Tie-breaker for events written within the same instant.
  seq bigint generated always as identity,
  from_status public.order_status,
  to_status public.order_status,
  courier_id uuid,
  -- Cash collected (payment_collected).
  amount_dh numeric(10, 2) check (amount_dh >= 0),
  -- Free text from the courier or the seller (note, duplicate_check).
  note text check (char_length(note) <= 1000),
  unique (id, shop_id),
  constraint order_events_status_check check (kind <> 'status_changed' or to_status is not null),
  constraint order_events_amount_check check (kind <> 'payment_collected' or amount_dh is not null),
  constraint order_events_order_fk foreign key (order_id, shop_id) references public.orders (id, shop_id) on delete cascade,
  constraint order_events_courier_fk foreign key (courier_id, shop_id) references public.couriers (id, shop_id) on delete set null (courier_id)
);
comment on table public.order_events is 'History of an order: who did what, when. Append-only: a row is never updated (undoing a validation deletes its event).';
create index order_events_shop_idx on public.order_events (shop_id);
create index order_events_order_idx on public.order_events (order_id, shop_id, created_at, seq);
create index order_events_courier_idx on public.order_events (courier_id, shop_id) where courier_id is not null;
create trigger order_events_append_only before update on public.order_events for each row execute function app.forbid_update();

-- Customers are written by the API (a message arrives from a new number); the seller reads them.
call app.secure_table('public.customers');
call app.secure_table('public.orders');
call app.secure_table('public.order_items');
call app.secure_table('public.order_events');
