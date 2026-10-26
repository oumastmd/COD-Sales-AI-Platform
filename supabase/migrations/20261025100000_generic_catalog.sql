-- Generic catalog: any shop sells any product.
--   categories     one table per shop, instead of the fixed list of jewel types (enum product_category)
--   options        a product names up to two options (« Couleur », « Taille »...); each variant carries their values (instead of metal + size_label)
--   variant_label  an order line keeps a copy of the variant's label (« Doré · 54 ») so the order never changes with the product
--   shop profile   what the shop is and sells, and the seller's instructions to the AI (shop_settings)
-- Existing data is converted, nothing is lost.

-- ---------------------------------------------------------------------------------------------------------------------
-- Categories
-- ---------------------------------------------------------------------------------------------------------------------

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  description text not null default '' check (char_length(description) <= 300),
  active boolean not null default true,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  unique (shop_id, name)
);
comment on table public.categories is 'Categories of a shop''s products (« Parfums femme », « Petit électroménager »...). A category with products is deactivated, not deleted.';
create index categories_shop_sort_idx on public.categories (shop_id, sort_order);
create trigger categories_touch_updated_at before update on public.categories for each row execute function app.touch_updated_at();
create trigger categories_sort_order before insert on public.categories for each row execute function app.assign_sort_order('bottom');
call app.secure_table('public.categories', 'edit', columns => array['name', 'description', 'active', 'sort_order']);
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.categories;
  end if;
end $$;

-- One category per jewel type already used by a shop.
insert into public.categories (shop_id, name, sort_order)
select p.shop_id,
       case p.category
         when 'ring' then 'Bagues' when 'necklace' then 'Colliers' when 'bracelet' then 'Bracelets'
         when 'earrings' then 'Boucles d''oreilles' when 'jewelry_set' then 'Parures' when 'bangle' then 'Joncs'
       end,
       min(array_position(enum_range(null::public.product_category), p.category))
from public.products p
group by p.shop_id, p.category;

alter table public.products add column category_id uuid;
update public.products p set category_id = c.id
from public.categories c
where c.shop_id = p.shop_id and c.name = case p.category
  when 'ring' then 'Bagues' when 'necklace' then 'Colliers' when 'bracelet' then 'Bracelets'
  when 'earrings' then 'Boucles d''oreilles' when 'jewelry_set' then 'Parures' when 'bangle' then 'Joncs'
end;
alter table public.products
  alter column category_id set not null,
  add constraint products_category_fk foreign key (category_id, shop_id) references public.categories (id, shop_id) on delete restrict,
  drop column category;
create index products_category_idx on public.products (category_id, shop_id);
grant insert (category_id) on public.products to authenticated;
grant update (category_id) on public.products to authenticated;

alter table public.packs drop column category;

-- ---------------------------------------------------------------------------------------------------------------------
-- Options of the variants
-- ---------------------------------------------------------------------------------------------------------------------

alter table public.products
  add column option1_name text check (char_length(btrim(option1_name)) between 1 and 30),
  add column option2_name text check (char_length(btrim(option2_name)) between 1 and 30),
  add constraint products_options_check check (option2_name is null or option1_name is not null);
comment on column public.products.option1_name is 'Name of the first option of the variants (« Couleur », « Finition »...); null = the product has a single variant.';
comment on column public.products.option2_name is 'Name of the second option (« Taille »...); only with a first option.';
grant insert (option1_name, option2_name) on public.products to authenticated;
grant update (option1_name, option2_name) on public.products to authenticated;

alter table public.variants
  add column option1 text check (char_length(btrim(option1)) between 1 and 40),
  add column option2 text check (char_length(btrim(option2)) between 1 and 40);
comment on column public.variants.option1 is 'Value of the product''s first option (« Doré »); null when the product has no option.';
comment on column public.variants.option2 is 'Value of the product''s second option (« 54 »).';

update public.variants set
  option1 = case metal when 'gold' then 'Doré' when 'silver' then 'Argenté' when 'rose' then 'Or rose' end,
  option2 = size_label;
update public.products p set option1_name = 'Finition' where exists (select 1 from public.variants v where v.product_id = p.id and v.shop_id = p.shop_id);
update public.products p set option2_name = 'Taille' where exists (select 1 from public.variants v where v.product_id = p.id and v.shop_id = p.shop_id and v.option2 is not null);

-- A variant's label as the customer and the seller read it (« Doré · 54 »).
create function app.variant_label(p_option1 text, p_option2 text) returns text
language sql immutable parallel safe set search_path = ''
as $$ select concat_ws(' · ', p_option1, p_option2) $$;

-- The order lines keep a copy of the label.
alter table public.order_items add column variant_label text not null default '';
update public.order_items set variant_label = app.variant_label(
  case metal when 'gold' then 'Doré' when 'silver' then 'Argenté' when 'rose' then 'Or rose' end, size_label);
comment on column public.order_items.variant_label is 'Label of the variant at the time of the order (« Doré · 54 »); copied so the order does not change with the product.';
comment on table public.order_items is 'Lines of an order. Name, variant label and unit price are copied at the time of the order.';
alter table public.order_items drop column metal, drop column size_label;

-- Messages, events and ads point at the variant instead of a finish.
alter table public.messages add column variant_id uuid;
alter table public.activity_events add column variant_id uuid;
alter table public.ads add column variant_id uuid;

update public.messages m set variant_id = (
  select v.id from public.variants v
  where v.product_id = m.product_id and v.shop_id = m.shop_id
  order by (v.metal is not distinct from m.metal) desc, v.created_at, v.id limit 1)
where m.product_id is not null;
update public.activity_events e set variant_id = (
  select v.id from public.variants v
  where v.product_id = e.product_id and v.shop_id = e.shop_id
  order by (v.metal is not distinct from e.metal) desc, v.created_at, v.id limit 1)
where e.product_id is not null and e.metal is not null;
update public.ads a set variant_id = (
  select v.id from public.variants v
  where v.product_id = a.product_id and v.shop_id = a.shop_id
  order by (v.metal is not distinct from a.metal) desc, v.created_at, v.id limit 1)
where a.product_id is not null and a.metal is not null;

alter table public.messages drop constraint messages_kind_check;
alter table public.messages drop column metal;
alter table public.messages
  add constraint messages_variant_fk foreign key (variant_id, shop_id) references public.variants (id, shop_id) on delete set null (variant_id),
  add constraint messages_kind_check check (
    coalesce(
      case kind
        when 'text' then sender in ('customer', 'ai', 'seller') and body is not null
        -- A voice note is stored before it is transcribed: duration and transcript come later.
        when 'voice' then sender = 'customer'
        when 'image' then sender in ('customer', 'ai', 'seller')
        when 'video' then sender in ('customer', 'ai', 'seller')
        when 'location' then sender = 'customer'
        when 'unsupported' then sender = 'customer'
        when 'recap' then sender = 'ai'
        when 'system' then sender = 'system' and system_event is not null
      end,
      false
    )
  );
comment on column public.messages.variant_id is 'image sent by the AI: the variant whose real photo was sent (its product is product_id).';
create index messages_variant_idx on public.messages (variant_id, shop_id) where variant_id is not null;

alter table public.activity_events drop column metal;
alter table public.activity_events add constraint activity_variant_fk foreign key (variant_id, shop_id) references public.variants (id, shop_id) on delete set null (variant_id);
create index activity_events_variant_idx on public.activity_events (variant_id, shop_id) where variant_id is not null;

grant insert (variant_id) on public.ads to authenticated;
grant update (variant_id) on public.ads to authenticated;
alter table public.ads drop column metal;
-- The variant of an ad is one of the ad's product (the prompt says « produit : X · variante »).
alter table public.variants add constraint variants_id_product_key unique (id, product_id, shop_id);
alter table public.ads add constraint ads_variant_fk foreign key (variant_id, product_id, shop_id) references public.variants (id, product_id, shop_id) on delete set null (variant_id);
create index ads_variant_idx on public.ads (variant_id, shop_id) where variant_id is not null;

alter table public.variants drop column metal, drop column size_label;
alter table public.variants add constraint variants_options_key unique nulls not distinct (product_id, shop_id, option1, option2);
alter table public.variants add constraint variants_option2_needs_option1 check (option2 is null or option1 is not null);
-- The variants are shown in the order the seller made them (« S, M, L », not « L, M, S »): a number that grows with each new
-- variant, the existing ones numbered by their options.
alter table public.variants add column sort_order bigint generated by default as identity;
update public.variants v set sort_order = o.n
from (select id, row_number() over (order by shop_id, product_id, option1, option2) as n from public.variants) o
where o.id = v.id;
comment on column public.variants.sort_order is 'Order of the variants of a product: the order they were made in.';
grant insert (option1, option2) on public.variants to authenticated;
grant update (option1, option2) on public.variants to authenticated;

drop type public.metal;
drop type public.product_category;
comment on table public.products is 'Products sold by the shop (fewer than 80 fit whole in the AI prompt; more are searched).';
comment on table public.variants is 'One sellable combination of a product: the values of its options (colour, size...), its stock and its photo. Stock changes through adjust_stock() or the API.';
comment on table public.packs is 'Bundles of products sold together below the sum of their prices (the sum comes from pack_items and the products'' prices).';

-- ---------------------------------------------------------------------------------------------------------------------
-- Shop profile and instructions of the AI
-- ---------------------------------------------------------------------------------------------------------------------

alter table public.shop_settings
  add column store_kind text not null default '' check (char_length(store_kind) <= 80),
  add column store_profile text not null default '' check (char_length(store_profile) <= 2000),
  add column ai_instructions text not null default '' check (char_length(ai_instructions) <= 4000),
  add column ai_instructions_updated_at timestamptz;
comment on column public.shop_settings.store_kind is 'The shop''s trade in a few words (« Bijoux fantaisie », « Parfums »).';
comment on column public.shop_settings.store_profile is 'What the shop is, what it sells, to whom (written by the seller, given to the AI).';
comment on column public.shop_settings.ai_instructions is 'The seller''s sales instructions to the AI. They come after the fixed platform rules, which win in case of conflict.';
comment on column public.shop_settings.ai_instructions_updated_at is 'When ai_instructions last changed (kept for the AI run log).';
comment on column public.shop_settings.quality_sheet is '« Informations produits et garanties »: the only source of the AI''s answers about materials, durability and warranty.';

create function app.stamp_ai_instructions() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.ai_instructions is distinct from old.ai_instructions then
    new.ai_instructions_updated_at := now();
  end if;
  return new;
end
$$;
create trigger shop_settings_stamp_ai_instructions before update on public.shop_settings for each row execute function app.stamp_ai_instructions();

-- ---------------------------------------------------------------------------------------------------------------------
-- Stats roll-up: the photo_sent events carry the variant instead of the finish
-- ---------------------------------------------------------------------------------------------------------------------

create or replace function app.refresh_shop_stats(p_shop uuid) returns void
language plpgsql
as $$
declare
  tz text;
  today date;
  c7 int; cp int; o7 int; op int;
  conv_pct int; conv_prev int;
  fr7 int; frp int; auto7 int; autop int;
  conf_n int; conf_d int; conf_pn int; conf_pd int;
  deliv_n int; deliv_ret int; deliv_d int;
  rev_t numeric; rev_y numeric;
  c_today int; c_yday int; o_today int; o_yday int;
  free_pct int;
  blocked_n int; top_word text; top_n int;
  asked int; voices int; last_reply int; uptime int;
begin
  select timezone into tz from public.shops where id = p_shop;
  if tz is null then return; end if;
  today := (now() at time zone tz)::date;

  -- 1. Per day, over the last 30 days: conversations, orders, first answer, share handled by the AI alone.
  with msg as (
    select (m.created_at at time zone tz)::date as d, m.conversation_id, m.sender, m.created_at
    from public.messages m
    join public.conversations c on c.id = m.conversation_id and c.shop_id = m.shop_id
    where m.shop_id = p_shop and not c.is_sandbox and m.created_at >= ((today - 29)::timestamp at time zone tz)
  ),
  per_conv as (
    select d, conversation_id, min(created_at) filter (where sender = 'customer') as first_at, bool_or(sender = 'seller') as seller_wrote
    from msg group by d, conversation_id
    having bool_or(sender = 'customer')
  ),
  answered as (
    select pc.d, extract(epoch from (r.t - pc.first_at)) as secs
    from per_conv pc
    cross join lateral (
      select min(m2.created_at) as t from public.messages m2
      where m2.shop_id = p_shop and m2.conversation_id = pc.conversation_id and m2.sender in ('ai', 'seller') and m2.created_at > pc.first_at
    ) r
    where r.t is not null
  ),
  conv_day as (
    select d, count(*) as n, round(100.0 * count(*) filter (where not seller_wrote) / count(*))::int as auto from per_conv group by d
  ),
  fr_day as (select d, round(avg(secs))::int as secs from answered group by d),
  order_day as (
    select (o.created_at at time zone tz)::date as d, count(*) as n
    from public.orders o
    where o.shop_id = p_shop and not o.is_sandbox and o.status <> 'duplicate' and o.created_at >= ((today - 29)::timestamp at time zone tz)
    group by 1
  ),
  days as (select d from conv_day union select d from order_day)
  insert into public.daily_stats (shop_id, day, conversations, orders, first_response_seconds, auto_percent)
  select p_shop, days.d, coalesce(conv_day.n, 0), coalesce(order_day.n, 0), fr_day.secs, conv_day.auto
  from days
  left join conv_day using (d) left join order_day using (d) left join fr_day using (d)
  on conflict (shop_id, day) do update
    set conversations = excluded.conversations, orders = excluded.orders,
        first_response_seconds = excluded.first_response_seconds, auto_percent = excluded.auto_percent;

  -- 2. The headline figures: this week against the week before.
  select coalesce(sum(conversations), 0), coalesce(sum(orders), 0) into c7, o7 from public.daily_stats where shop_id = p_shop and day between today - 6 and today;
  select coalesce(sum(conversations), 0), coalesce(sum(orders), 0) into cp, op from public.daily_stats where shop_id = p_shop and day between today - 13 and today - 7;
  conv_pct := case when c7 = 0 then 0 else round(100.0 * o7 / c7) end;
  conv_prev := case when cp = 0 then 0 else round(100.0 * op / cp) end;
  select coalesce(round(avg(first_response_seconds)), 0) into fr7 from public.daily_stats where shop_id = p_shop and day between today - 6 and today;
  select coalesce(round(avg(first_response_seconds)), 0) into frp from public.daily_stats where shop_id = p_shop and day between today - 13 and today - 7;
  select coalesce(round(avg(auto_percent)), 0) into auto7 from public.daily_stats where shop_id = p_shop and day between today - 6 and today;
  select coalesce(round(avg(auto_percent)), 0) into autop from public.daily_stats where shop_id = p_shop and day between today - 13 and today - 7;

  select count(*) filter (where status in ('confirmed', 'preparing', 'shipped', 'delivered', 'paid')),
         count(*) filter (where status not in ('new', 'duplicate'))
    into conf_n, conf_d
    from public.orders where shop_id = p_shop and not is_sandbox and created_at >= ((today - 6)::timestamp at time zone tz);
  select count(*) filter (where status in ('confirmed', 'preparing', 'shipped', 'delivered', 'paid')),
         count(*) filter (where status not in ('new', 'duplicate'))
    into conf_pn, conf_pd
    from public.orders where shop_id = p_shop and not is_sandbox
      and created_at >= ((today - 13)::timestamp at time zone tz) and created_at < ((today - 6)::timestamp at time zone tz);

  select count(*) filter (where status in ('delivered', 'paid')), count(*) filter (where status = 'returned'),
         count(*) filter (where status in ('delivered', 'paid', 'returned'))
    into deliv_n, deliv_ret, deliv_d
    from public.orders where shop_id = p_shop and not is_sandbox and created_at >= ((today - 29)::timestamp at time zone tz);

  select coalesce(sum(total_dh) filter (where (created_at at time zone tz)::date = today), 0),
         coalesce(sum(total_dh) filter (where (created_at at time zone tz)::date = today - 1), 0)
    into rev_t, rev_y
    from public.orders where shop_id = p_shop and not is_sandbox and status not in ('cancelled', 'duplicate') and created_at >= ((today - 1)::timestamp at time zone tz);
  select coalesce(sum(conversations) filter (where day = today), 0), coalesce(sum(conversations) filter (where day = today - 1), 0),
         coalesce(sum(orders) filter (where day = today), 0), coalesce(sum(orders) filter (where day = today - 1), 0),
         coalesce(max(free_percent) filter (where day = today), 0)
    into c_today, c_yday, o_today, o_yday, free_pct
    from public.daily_stats where shop_id = p_shop and day between today - 1 and today;

  select count(*) into blocked_n from public.ai_runs where shop_id = p_shop and not sandbox and check_result = 'blocked' and created_at > now() - interval '7 days';
  select blocked_phrase, count(*) into top_word, top_n from public.escalations
    where shop_id = p_shop and not from_sandbox and reason = 'blocked' and blocked_phrase is not null and created_at > now() - interval '7 days'
    group by blocked_phrase order by count(*) desc, blocked_phrase limit 1;
  select count(*) into asked from public.escalations where shop_id = p_shop and not from_sandbox and created_at > now() - interval '7 days';
  select count(*) into voices from public.messages m join public.conversations c on c.id = m.conversation_id and c.shop_id = m.shop_id
    where m.shop_id = p_shop and not c.is_sandbox and m.kind = 'voice' and m.transcript is not null and m.created_at > now() - interval '7 days';
  select coalesce(extract(epoch from now() - max(m.created_at))::int, 0) into last_reply
    from public.messages m join public.conversations c on c.id = m.conversation_id and c.shop_id = m.shop_id
    where m.shop_id = p_shop and not c.is_sandbox and m.sender = 'ai';
  select least(999, extract(epoch from now() - created_at)::int / 3600) into uptime from public.shops where id = p_shop;

  insert into public.shop_metrics (shop_id, metric, value, delta, label, computed_at)
  select p_shop, v.metric, v.value, v.delta, v.label, now() from (values
    ('first_response_seconds', fr7::numeric, (fr7 - frp)::numeric, null::text),
    ('ai_handled_percent', auto7::numeric, (auto7 - autop)::numeric, null),
    ('conversion_percent', conv_pct::numeric, (conv_pct - conv_prev)::numeric, null),
    ('confirmation_percent', (case when conf_d = 0 then 0 else round(100.0 * conf_n / conf_d) end)::numeric,
       ((case when conf_d = 0 then 0 else round(100.0 * conf_n / conf_d) end) - (case when conf_pd = 0 then 0 else round(100.0 * conf_pn / conf_pd) end))::numeric, null),
    ('delivery_percent', (case when deliv_d = 0 then 0 else round(100.0 * deliv_n / deliv_d) end)::numeric, 0::numeric, null),
    ('return_percent', (case when deliv_d = 0 then 0 else round(100.0 * deliv_ret / deliv_d) end)::numeric, 0::numeric, null),
    ('revenue_today_dh', rev_t, (case when rev_y = 0 then 0 else round(100.0 * (rev_t - rev_y) / rev_y) end)::numeric, null),
    ('conversations_delta_percent', (case when c_yday = 0 then 0 else round(100.0 * (c_today - c_yday) / c_yday) end)::numeric, 0::numeric, null),
    ('orders_delta_vs_yesterday', (o_today - o_yday)::numeric, 0::numeric, null),
    ('free_share_percent', free_pct::numeric, 0::numeric, null),
    ('blocked_this_week', blocked_n::numeric, 0::numeric, null),
    ('blocked_top_word_count', coalesce(top_n, 0)::numeric, 0::numeric, coalesce(top_word, '')),
    ('questions_asked_before', asked::numeric, 0::numeric, null),
    ('voice_notes_transcribed', voices::numeric, 0::numeric, null),
    ('last_reply_seconds', last_reply::numeric, 0::numeric, null),
    ('ai_uptime_hours', uptime::numeric, 0::numeric, null)
  ) as v(metric, value, delta, label)
  on conflict (shop_id, metric) do update set value = excluded.value, delta = excluded.delta, label = excluded.label, computed_at = excluded.computed_at;

  -- 3. The feed: each line is written once, from the row it tells about.
  insert into public.activity_events (shop_id, kind, occurred_at, customer_id, conversation_id, escalation_id, word, source)
  select e.shop_id, (case when e.reason = 'blocked' then 'reply_blocked' else 'ai_asked' end)::public.activity_kind, e.created_at, c.customer_id,
         e.conversation_id, e.id, case when e.reason = 'blocked' then e.blocked_phrase end, 'esc:' || e.id
  from public.escalations e join public.conversations c on c.id = e.conversation_id and c.shop_id = e.shop_id
  where e.shop_id = p_shop and not e.from_sandbox and e.created_at > now() - interval '30 days'
  on conflict do nothing;

  insert into public.activity_events (shop_id, kind, occurred_at, customer_id, order_id, amount_dh, source)
  select o.shop_id, 'order_to_validate', min(oe.created_at), o.customer_id, o.id, o.total_dh, 'otv:' || o.id
  from public.orders o join public.order_events oe on oe.order_id = o.id and oe.shop_id = o.shop_id and oe.to_status = 'to_validate'
  where o.shop_id = p_shop and not o.is_sandbox and o.created_at > now() - interval '30 days'
  group by o.shop_id, o.customer_id, o.id, o.total_dh
  on conflict do nothing;

  insert into public.activity_events (shop_id, kind, occurred_at, customer_id, order_id, source)
  select o.shop_id, 'order_awaiting_phone', o.created_at, o.customer_id, o.id, 'oap:' || o.id
  from public.orders o
  where o.shop_id = p_shop and not o.is_sandbox and o.status = 'new' and o.created_at > now() - interval '30 days'
  on conflict do nothing;

  insert into public.activity_events (shop_id, kind, occurred_at, customer_id, conversation_id, product_id, variant_id, source)
  select m.shop_id, 'photo_sent', m.created_at, c.customer_id, m.conversation_id, m.product_id, m.variant_id, 'ph:' || m.id
  from public.messages m join public.conversations c on c.id = m.conversation_id and c.shop_id = m.shop_id
  where m.shop_id = p_shop and not c.is_sandbox and m.sender = 'ai' and m.kind = 'image' and m.created_at > now() - interval '30 days'
  on conflict do nothing;
end;
$$;
revoke all on function app.refresh_shop_stats(uuid) from public;
grant execute on function app.refresh_shop_stats(uuid) to service_role;
