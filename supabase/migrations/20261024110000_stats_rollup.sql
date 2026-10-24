-- The figures of « Accueil », « Statistiques » and « Coûts », and the feed « Ce que l’IA vient de faire », computed from the
-- shop's own messages, orders, questions and runs. Nothing writes them as things happen: a job calls app.refresh_shop_stats
-- every minute (safe to repeat, it recomputes from the source tables, never adds). The sandbox is never counted.

alter table public.activity_events add column source text;
comment on column public.activity_events.source is 'What the line was derived from (« esc:<id> »): the roll-up writes each line once.';
create unique index activity_events_source_key on public.activity_events (shop_id, source) where source is not null;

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

  insert into public.activity_events (shop_id, kind, occurred_at, customer_id, conversation_id, product_id, metal, source)
  select m.shop_id, 'photo_sent', m.created_at, c.customer_id, m.conversation_id, m.product_id, m.metal, 'ph:' || m.id
  from public.messages m join public.conversations c on c.id = m.conversation_id and c.shop_id = m.shop_id
  where m.shop_id = p_shop and not c.is_sandbox and m.sender = 'ai' and m.kind = 'image' and m.created_at > now() - interval '30 days'
  on conflict do nothing;
end;
$$;
revoke all on function app.refresh_shop_stats(uuid) from public;
grant execute on function app.refresh_shop_stats(uuid) to service_role;
