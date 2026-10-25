// Builds supabase/seed.sql from supabase/seed-data/demo-data.json (the demo data of the Flutter app, exported by
// apps/app/tool/export_demo_data.dart). Deterministic: the same JSON always gives the same SQL, with the same ids.
//
//   node tools/db/build-seed.mjs            writes supabase/seed.sql
//   node tools/db/build-seed.mjs --check    exits 1 if supabase/seed.sql is not up to date
//
// Local development data only: `supabase db reset` loads it; never apply it to a hosted project.
import { createHash } from 'node:crypto'
import { readFileSync, writeFileSync, existsSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..')
const inputPath = join(root, 'supabase', 'seed-data', 'demo-data.json')
const outputPath = join(root, 'supabase', 'seed.sql')
const data = JSON.parse(readFileSync(inputPath, 'utf8'))

// ---------------------------------------------------------------------------------------------------------------------
// Identifiers: UUID v5 of "<kind>:<id in the app>" in a fixed namespace, so every run gives the same ids.
// ---------------------------------------------------------------------------------------------------------------------

const NAMESPACE = '6f1e7a52-9c3d-4b1a-8e2f-0d5c4a7b9e11'

function uuid5(name) {
  const hash = createHash('sha1').update(Buffer.from(NAMESPACE.replace(/-/g, ''), 'hex')).update(name, 'utf8').digest()
  hash[6] = (hash[6] & 0x0f) | 0x50
  hash[8] = (hash[8] & 0x3f) | 0x80
  const h = hash.subarray(0, 16).toString('hex')
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-${h.slice(12, 16)}-${h.slice(16, 20)}-${h.slice(20, 32)}`
}

const id = (kind, key) => uuid5(`${kind}:${key}`)
const SHOP_ID = id('shop', 'demo')
const USER_ID = id('user', 'salma')
const TIMEZONE = 'Africa/Casablanca'

// ---------------------------------------------------------------------------------------------------------------------
// SQL literals
// ---------------------------------------------------------------------------------------------------------------------

const str = (s) => (s == null ? 'null' : `'${String(s).replace(/'/g, "''")}'`)
const num = (n) => (n == null ? 'null' : String(n))
const bool = (b) => (b == null ? 'null' : b ? 'true' : 'false')
const uuidLit = (u) => (u == null ? 'null' : `'${u}'`)
const textArray = (list) => (list.length === 0 ? `'{}'::text[]` : `array[${list.map(str).join(', ')}]`)
const json = (value) => `'${JSON.stringify(value).replace(/'/g, "''")}'::jsonb`

const pad = (n) => String(n).padStart(2, '0')

// The app writes the wall-clock time of the shop with a Z suffix (see _meta.times in the JSON). Real instants are
// that wall-clock time in the shop's time zone.
function offsetMinutes(utcMs) {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat('en-US', {
      timeZone: TIMEZONE, hourCycle: 'h23', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', second: '2-digit',
    })
      .formatToParts(new Date(utcMs))
      .map((p) => [p.type, p.value]),
  )
  return Math.round((Date.UTC(+parts.year, +parts.month - 1, +parts.day, +parts.hour, +parts.minute, +parts.second) - utcMs) / 60000)
}

function instant(wall) {
  if (wall == null) return null
  const wallMs = Date.parse(wall)
  const guess = wallMs - 60 * 60000
  const utc = new Date(wallMs - offsetMinutes(guess) * 60000)
  return `${utc.getUTCFullYear()}-${pad(utc.getUTCMonth() + 1)}-${pad(utc.getUTCDate())} ${pad(utc.getUTCHours())}:${pad(utc.getUTCMinutes())}:${pad(utc.getUTCSeconds())}+00`
}

const ts = (wall) => (wall == null ? 'null' : `'${instant(wall)}'::timestamptz`)
const day = (wall) => (wall == null ? 'null' : `'${wall.slice(0, 10)}'::date`)
const hour = (h) => `'${pad(h)}:00'::time`

const snake = (s) => s.replace(/[A-Z]/g, (c) => `_${c.toLowerCase()}`)
const phone = (p) => p.replace(/\s+/g, '')

const fail = (message) => {
  throw new Error(message)
}
const must = (map, key, what) => map.get(key) ?? fail(`${what}: unknown ${key}`)

// ---------------------------------------------------------------------------------------------------------------------
// Enum mappings (Dart name -> SQL value)
// ---------------------------------------------------------------------------------------------------------------------

const ORDER_STATUS = {
  newOrder: 'new', toValidate: 'to_validate', confirmed: 'confirmed', preparing: 'preparing', shipped: 'shipped',
  delivered: 'delivered', paid: 'paid', unreachable: 'unreachable', postponed: 'postponed', cancelled: 'cancelled',
  returned: 'returned', duplicate: 'duplicate',
}
const CONVERSATION_MODE = { ai: 'ai', seller: 'seller', waiting: 'waiting', toHandle: 'to_handle' }
const LANGUAGE = { darijaLatin: 'darija_latin', darijaArabic: 'darija_arabic', french: 'french' }
const OFFER_KIND = { freeShipping: 'free_shipping', secondHalfPrice: 'second_half_price', specialPrice: 'special_price' }
const HUMAN_KIND = { complaint: 'complaint', exchange: 'exchange', productReturn: 'return' }
// The demo shop sells jewels: its categories and options are data, not code.
const CATEGORY_NAME = { ring: 'Bagues', necklace: 'Colliers', bracelet: 'Bracelets', earrings: "Boucles d'oreilles", jewelrySet: 'Parures', bangle: 'Joncs' }
const FINISH = { gold: 'Doré', silver: 'Argenté', rose: 'Or rose' }
const variantLabel = (metal, size) => [FINISH[metal], size].filter(Boolean).join(' · ')
const mapped = (table, key, what) => table[key] ?? fail(`${what}: unmapped value ${key}`)

// ---------------------------------------------------------------------------------------------------------------------
// Lookups
// ---------------------------------------------------------------------------------------------------------------------

const mustName = (k) => CATEGORY_NAME[k] ?? fail(`unknown category ${k}`)
const products = new Map(data.products.map((p) => [p.id, p]))
const variants = new Map()
const variantByKey = new Map()
for (const p of data.products) {
  for (const v of p.variants) {
    variants.set(v.id, v)
    variantByKey.set(`${p.id}|${v.metal}|${v.size ?? ''}`, v)
  }
}
// The variant a message, an ad or an activity line points at: the first of the product with that finish.
const variantOf = (productId, metal, what) =>
  id('variant', (must(products, productId, what).variants.find((v) => v.metal === metal) ?? fail(`${what}: no ${metal} variant for ${productId}`)).id)
const customers = new Map(data.customers.map((c) => [c.id, c]))
const cities = new Map(data.cities.map((c) => [c.name, c]))
const orders = new Map(data.orders.map((o) => [o.id, o]))
const conversations = new Map(data.conversations.map((c) => [c.id, c]))

function shortName(name) {
  const parts = name.trim().split(/\s+/)
  return parts.length > 1 ? `${parts[0]} ${parts[parts.length - 1][0]}.` : parts[0]
}
const customersByShortName = new Map()
for (const c of data.customers) customersByShortName.set(shortName(c.name), [...(customersByShortName.get(shortName(c.name)) ?? []), c])

// ---------------------------------------------------------------------------------------------------------------------
// Output
// ---------------------------------------------------------------------------------------------------------------------

const out = []
const line = (s = '') => out.push(s)
const section = (title) => {
  line()
  line(`-- ${'-'.repeat(117)}`)
  line(`-- ${title}`)
  line(`-- ${'-'.repeat(117)}`)
  line()
}

function insert(table, columns, rows) {
  if (rows.length === 0) return
  line(`insert into ${table} (${columns.join(', ')}) values`)
  rows.forEach(({ values, note }, i) => line(`  (${values.join(', ')})${i < rows.length - 1 ? ',' : ';'}${note ? ` -- ${note}` : ''}`))
  line()
}

line('-- Demo data of the shop « COD Agent », identical to what the Flutter app shows (the prototype\'s data).')
line('-- GENERATED by tools/db/build-seed.mjs from supabase/seed-data/demo-data.json: do not edit, run the script again.')
line('--')
line('-- LOCAL DEVELOPMENT ONLY. `supabase db reset` loads this file. It creates a demo login (salma@boutique.ma) with a')
line('-- well-known password: never apply it to a hosted project (no `supabase db push --include-seed`).')
line()
line('do $$')
line('begin')
line("  if exists (select 1 from public.shops) then")
line("    raise exception 'seed.sql expects an empty database: run supabase db reset';")
line('  end if;')
line('end')
line('$$;')

// -- Shop and demo login ------------------------------------------------------------------------------------------------

section('Shop and demo login')
line('insert into auth.users (')
line('  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data,')
line('  created_at, updated_at, confirmation_token, recovery_token, email_change, email_change_token_new')
line(') values (')
line(`  '00000000-0000-0000-0000-000000000000', '${USER_ID}', 'authenticated', 'authenticated', 'salma@boutique.ma',`)
line("  extensions.crypt('motdepasse', extensions.gen_salt('bf')), now(), '{\"provider\": \"email\", \"providers\": [\"email\"]}',")
line("  '{\"display_name\": \"Salma\"}', now(), now(), '', '', '', ''")
line(');')
line()
line('insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at) values (')
line(`  gen_random_uuid(), '${USER_ID}', '${USER_ID}', 'email',`)
line(`  '{"sub": "${USER_ID}", "email": "salma@boutique.ma", "email_verified": true, "phone_verified": false}', now(), now(), now()`)
line(');')
line()
insert('public.shops', ['id', 'name', 'timezone'], [{ values: [uuidLit(SHOP_ID), str(data.settings.shop_name), str(TIMEZONE)], note: 'last_order_number follows the orders below' }])
insert('public.profiles', ['user_id', 'display_name'], [{ values: [uuidLit(USER_ID), str('Salma')] }])
insert('public.shop_members', ['shop_id', 'user_id', 'role'], [{ values: [uuidLit(SHOP_ID), uuidLit(USER_ID), str('owner')] }])
line('-- Fictitious WhatsApp channel of the demo shop (not a real Meta identifier): lets the local simulator find its shop.')
insert('public.whatsapp_channels', ['id', 'shop_id', 'phone_number_id', 'waba_id', 'display_phone'], [
  { values: [uuidLit(id('channel', 'demo')), uuidLit(SHOP_ID), str('100000000000001'), str('200000000000001'), str('+212600000000')] },
])

const STORE_PROFILE = "Boutique en ligne de bijoux fantaisie en acier inoxydable (bagues, colliers, bracelets, boucles d'oreilles, parures), pour les femmes de 18 à 40 ans. Livraison dans tout le Maroc, paiement à la livraison."
const AI_INSTRUCTIONS = "Sois chaleureuse et brève. Pour une cliente qui hésite, propose une parure plutôt qu'une pièce seule. Parle toujours de l'ouverture du colis à la livraison."
const s = data.settings
const st = data.shop_stats
line('-- The settings row was created with the shop (trigger); fill it in.')
line('update public.shop_settings set')
line(`  ai_tone = ${str(s.tone)}, use_emojis = ${bool(s.emojis)}, ai_paused = ${bool(s.paused)}, parcel_opening_allowed = ${bool(s.parcel_opening_allowed)},`)
line(`  quiet_hours_enabled = ${bool(s.quiet_hours_on)}, quiet_start = ${hour(s.quiet_start_hour)}, quiet_end = ${hour(s.quiet_end_hour)}, fallback_minutes = ${num(s.fallback_minutes)},`)
line(`  notify_questions = ${bool(s.notify_questions)}, notify_orders = ${bool(s.notify_orders)}, notify_budget = ${bool(s.notify_budget)}, notify_evening_recap = ${bool(s.notify_evening_recap)},`)
line(`  monthly_budget_dh = ${num(st.monthly_budget)}, budget_alert_percent = ${num(st.budget_alert_percent)}, cost_per_order_goal_dh = ${num(st.cost_per_order_goal)},`)
line(`  store_kind = 'Bijoux fantaisie',`)
line(`  store_profile = ${str(STORE_PROFILE)},`)
line(`  ai_instructions = ${str(AI_INSTRUCTIONS)},`)
line(`  quality_sheet = ${str(data.rules.quality)},`)
line(`  return_policy = ${str(data.rules.return_policy)}`)
line(`where shop_id = '${SHOP_ID}';`)
line()

// -- Catalog ------------------------------------------------------------------------------------------------------------

section('Catalog: categories, products, variants, packs, ads, offers')
const categoryKeys = [...new Set(data.products.map((p) => p.category))].sort((a, b) => Object.keys(CATEGORY_NAME).indexOf(a) - Object.keys(CATEGORY_NAME).indexOf(b))
insert(
  'public.categories',
  ['id', 'shop_id', 'name', 'sort_order'],
  categoryKeys.map((k, i) => ({ values: [uuidLit(id('category', k)), uuidLit(SHOP_ID), str(mustName(k)), num(i + 1)], note: k })),
)
insert(
  'public.products',
  ['id', 'shop_id', 'name', 'category_id', 'option1_name', 'option2_name', 'description', 'price_dh', 'best_seller', 'alt_names', 'selling_points', 'video_seconds', 'sort_order'],
  data.products.map((p, i) => ({
    values: [uuidLit(id('product', p.id)), uuidLit(SHOP_ID), str(p.name), uuidLit(id('category', p.category)), str('Finition'), str(p.variants.some((v) => v.size) ? 'Taille' : null), str(p.description), num(p.price), bool(p.best_seller), textArray(p.alt_names), textArray(p.points), num(p.video_seconds), num(i + 1)],
    note: p.id,
  })),
)

// The demo jewels have no real photo file yet: a variant that "has a photo" in the prototype gets a placeholder path.
insert(
  'public.variants',
  ['id', 'shop_id', 'product_id', 'option1', 'option2', 'stock', 'photo_path'],
  data.products.flatMap((p) =>
    p.variants.map((v) => ({
      values: [uuidLit(id('variant', v.id)), uuidLit(SHOP_ID), uuidLit(id('product', p.id)), str(FINISH[v.metal]), str(v.size), num(v.stock), str(v.has_photo ? `${SHOP_ID}/demo/${v.id}.jpg` : null)],
      note: v.id,
    })),
  ),
)

// What each pack contains (the app keeps only a text), checked against the sum the app shows.
const PACK_ITEMS = {
  'Parure Lune': [['p2', 1], ['p4', 1]],
  'Parure Reine': [['p2', 1], ['p3', 1], ['p4', 1]],
  'Duo Soleil': [['p1', 2]],
}
insert(
  'public.packs',
  ['id', 'shop_id', 'name', 'composition', 'price_dh', 'masculine_name', 'sold_this_month', 'sort_order'],
  data.packs.map((p, i) => ({
    values: [uuidLit(id('pack', p.name)), uuidLit(SHOP_ID), str(p.name), str(p.composition), num(p.price), bool(p.masculine_name), num(p.sold_this_month), num(i + 1)],
  })),
)
const packRows = []
for (const p of data.packs) {
  const items = PACK_ITEMS[p.name] ?? fail(`pack ${p.name}: no items declared`)
  const sum = items.reduce((total, [pid, qty]) => total + must(products, pid, `pack ${p.name}`).price * qty, 0)
  if (sum !== p.separate_price) fail(`pack ${p.name}: items add up to ${sum}, the app shows ${p.separate_price}`)
  for (const [pid, qty] of items) packRows.push({ values: [uuidLit(id('pack', p.name)), uuidLit(id('product', pid)), uuidLit(SHOP_ID), num(qty)], note: `${p.name}: ${pid} x ${qty}` })
}
insert('public.pack_items', ['pack_id', 'product_id', 'shop_id', 'quantity'], packRows)

insert(
  'public.ads',
  ['id', 'shop_id', 'name', 'network', 'format', 'launched_on', 'product_id', 'variant_id'],
  data.ads.map((a) => ({
    values: [uuidLit(id('ad', a.id)), uuidLit(SHOP_ID), str(a.name), str(a.network), str(a.format), day(a.date), uuidLit(id('product', must(products, a.product_id, `ad ${a.id}`).id)), uuidLit(a.metal ? variantOf(a.product_id, a.metal, `ad ${a.id}`) : null)],
    note: a.id,
  })),
)

insert(
  'public.offers',
  ['id', 'shop_id', 'name', 'kind', 'starts_on', 'ends_on', 'active', 'min_quantity', 'discount_percent', 'special_price_dh', 'target_product_id', 'created_at'],
  data.offers.map((o, i) => {
    const kind = mapped(OFFER_KIND, o.kind, `offer ${o.id}`)
    // The app keeps only a name; the parameters the server needs are read from it (and checked).
    const price = kind === 'special_price' ? Number((o.name.match(/(\d+)\s*DH/) ?? fail(`offer ${o.id}: no price in the name`))[1]) : null
    const discount = kind === 'second_half_price' ? Number((o.name.match(/(\d+)\s*%/) ?? fail(`offer ${o.id}: no discount in the name`))[1]) : null
    const target = kind === 'special_price' ? data.products.find((p) => o.name.startsWith(p.name)) ?? fail(`offer ${o.id}: no jewel in the name`) : null
    return {
      values: [
        uuidLit(id('offer', o.id)), uuidLit(SHOP_ID), str(o.name), str(kind), day(o.from), day(o.to), bool(o.active),
        num(kind === 'free_shipping' || kind === 'second_half_price' ? 2 : null), num(discount), num(price), uuidLit(target ? id('product', target.id) : null),
        // Offers are listed newest first: the first of the app's list is the newest (one minute apart keeps the order).
        ts(new Date(Date.UTC(2026, 8, 1, 9, 0, 0) - i * 60000).toISOString()),
      ],
      note: o.id,
    }
  }),
)

// -- Delivery -----------------------------------------------------------------------------------------------------------

section('Delivery: cities and couriers')
insert(
  'public.cities',
  ['id', 'shop_id', 'name', 'alt_names', 'fee_dh', 'delivery_hours', 'served', 'sort_order'],
  data.cities.map((c, i) => ({ values: [uuidLit(id('city', c.name)), uuidLit(SHOP_ID), str(c.name), textArray(c.alt_names), num(c.fee), num(c.delivery_hours), bool(c.served), num(i + 1)] })),
)
insert(
  'public.couriers',
  ['id', 'shop_id', 'name', 'contact_name', 'phone', 'served_cities', 'active', 'sort_order'],
  data.couriers.map((c, i) => ({
    values: [uuidLit(id('courier', c.id)), uuidLit(SHOP_ID), str(c.name), str(c.contact), str(phone(c.phone)), textArray(c.cities), bool(c.active), num(i + 1)],
    note: c.id,
  })),
)

// -- Customers and orders -----------------------------------------------------------------------------------------------

section('Customers')
insert(
  'public.customers',
  ['id', 'shop_id', 'name', 'phone', 'wa_id', 'city', 'avatar_hue'],
  data.customers.map((c) => ({
    values: [uuidLit(id('customer', c.id)), uuidLit(SHOP_ID), str(c.name), str(phone(c.phone)), str(phone(c.phone).slice(1)), str(c.city), num(c.avatar_hue)],
    note: c.id,
  })),
)

section('Orders, their lines and their history')
const orderRows = []
const itemRows = []
const eventRows = []
for (const o of data.orders) {
  const customer = must(customers, o.customer_id, `order ${o.id}`)
  const city = cities.get(customer.city)
  const subtotal = o.total - o.fee
  let lines = 0
  let position = 0
  for (const item of o.items) {
    const product = must(products, item.product_id, `order ${o.id}`)
    const variant = must(variantByKey, `${item.product_id}|${item.metal}|${item.size ?? ''}`, `order ${o.id} line`)
    lines += product.price * item.quantity
    itemRows.push({
      values: [uuidLit(id('order-item', `${o.id}:${variant.id}`)), uuidLit(SHOP_ID), uuidLit(id('order', o.id)), num(position++), uuidLit(id('variant', variant.id)), 'null', uuidLit(id('product', product.id)), str(product.name), str(variantLabel(item.metal, item.size)), num(item.quantity), num(product.price), ts(o.created_at)],
      note: `#${o.id}: ${variant.id} x ${item.quantity}`,
    })
  }
  if (lines !== subtotal) fail(`order ${o.id}: lines add up to ${lines}, the app shows ${subtotal}`)
  orderRows.push({
    values: [
      uuidLit(id('order', o.id)), uuidLit(SHOP_ID), num(o.id), uuidLit(id('customer', o.customer_id)), str(mapped(ORDER_STATUS, o.status, `order ${o.id}`)),
      str(customer.name), str(phone(customer.phone)), uuidLit(city ? id('city', city.name) : null), str(customer.city), str(o.address), num(subtotal), num(o.fee), num(o.total),
      uuidLit(o.courier_id ? id('courier', o.courier_id) : null), uuidLit(o.ad_id ? id('ad', o.ad_id) : null), str(o.note), num(o.ai_cost), ts(o.created_at),
    ],
    note: `#${o.id}`,
  })
  o.events.forEach((e, i) =>
    eventRows.push({
      values: [
        uuidLit(id('order-event', `${o.id}:${i}`)), uuidLit(SHOP_ID), uuidLit(id('order', o.id)), str(e.actor), str(snake(e.kind)), ts(e.at),
        'null', str(e.status ? mapped(ORDER_STATUS, e.status, `order ${o.id} event`) : null), uuidLit(e.courier_id ? id('courier', e.courier_id) : null), num(e.amount), str(e.note),
      ],
      note: `#${o.id}: ${e.kind}`,
    }),
  )
}
insert(
  'public.orders',
  ['id', 'shop_id', 'number', 'customer_id', 'status', 'recipient_name', 'recipient_phone', 'city_id', 'city_name', 'address', 'subtotal_dh', 'delivery_fee_dh', 'total_dh', 'courier_id', 'ad_id', 'note', 'cost_dh', 'created_at'],
  orderRows,
)
insert('public.order_items', ['id', 'shop_id', 'order_id', 'position', 'variant_id', 'pack_id', 'product_id', 'product_name', 'variant_label', 'quantity', 'unit_price_dh', 'created_at'], itemRows)
insert('public.order_events', ['id', 'shop_id', 'order_id', 'actor', 'kind', 'created_at', 'from_status', 'to_status', 'courier_id', 'amount_dh', 'note'], eventRows)

// -- Conversations ------------------------------------------------------------------------------------------------------

section('Conversations and messages')
insert(
  'public.conversations',
  ['id', 'shop_id', 'customer_id', 'mode', 'unread_count', 'ad_id', 'language', 'active_order_id', 'cost_dh', 'free_until', 'last_activity_at', 'created_at'],
  data.conversations.map((c) => {
    const first = c.messages[0]?.at ?? c.last_activity_at
    return {
      values: [
        uuidLit(id('conversation', c.id)), uuidLit(SHOP_ID), uuidLit(id('customer', must(customers, c.customer_id, `conversation ${c.id}`).id)),
        str(mapped(CONVERSATION_MODE, c.mode, `conversation ${c.id}`)), num(c.unread), uuidLit(c.ad_id ? id('ad', c.ad_id) : null), str(mapped(LANGUAGE, c.language, `conversation ${c.id}`)),
        uuidLit(c.order_id != null ? id('order', must(orders, c.order_id, `conversation ${c.id}`).id) : null), num(c.cost), ts(c.free_until), ts(c.last_activity_at), ts(first),
      ],
      note: c.id,
    }
  }),
)

const messageRows = []
for (const c of data.conversations) {
  for (const m of c.messages) {
    const conversation = uuidLit(id('conversation', c.id))
    let body = null, translation = null, transcript = null, duration = null, productId = null, variantId = null, why = [], relayed = false, original = null, template = false, systemEvent = null, payload = {}, status = m.status
    switch (m.kind) {
      case 'text':
        body = m.text; translation = m.translation; why = m.why ?? []; relayed = m.relayed ?? false; original = m.original; template = m.template ?? false
        break
      case 'voice':
        transcript = m.transcript; translation = m.translation; duration = m.duration_seconds
        break
      case 'image':
        body = m.caption; productId = id('product', must(products, m.product_id, `message ${m.id}`).id); variantId = m.metal ? variantOf(m.product_id, m.metal, `message ${m.id}`) : null; why = m.why ?? []
        break
      case 'recap':
        payload = { lines: m.lines, total: m.total, address: m.address, question: m.question }; why = m.why ?? []
        break
      case 'system':
        systemEvent = snake(m.event)
        payload = Object.fromEntries(
          Object.entries({
            ad_id: m.ad_id ? id('ad', m.ad_id) : null,
            reason: m.reason,
            order_id: m.order_id != null ? id('order', must(orders, m.order_id, `message ${m.id}`).id) : null,
            order_number: m.order_id,
            order_status: m.order_status ? mapped(ORDER_STATUS, m.order_status, `message ${m.id}`) : null,
            word: m.word,
            request_kind: m.request_kind ? mapped(HUMAN_KIND, m.request_kind, `message ${m.id}`) : null,
          }).filter(([, v]) => v != null),
        )
        break
      default:
        fail(`message ${m.id}: unknown kind ${m.kind}`)
    }
    // The voice waveform of the app is drawn from the digits of the message id (`m12`): keep them as the order of storage.
    const seq = Number((m.id.match(/^m(\d+)$/) ?? fail(`message ${m.id}: unexpected id`))[1])
    messageRows.push({
      values: [
        uuidLit(id('message', m.id)), num(seq), uuidLit(SHOP_ID), conversation, str(m.kind), str(m.sender), ts(m.at), str(status), str(body), str(translation), num(duration), str(transcript),
        uuidLit(productId), uuidLit(variantId), textArray(why), bool(relayed), str(original), bool(template), str(systemEvent), json(payload),
      ],
      note: `${c.id}: ${m.id}`,
    })
  }
}
line('insert into public.messages (id, seq, shop_id, conversation_id, kind, sender, created_at, status, body, translation_fr, duration_seconds, transcript, product_id, variant_id, why, relayed, original_body, is_template, system_event, payload)')
line('overriding system value values')
messageRows.forEach(({ values, note }, i) => line(`  (${values.join(', ')})${i < messageRows.length - 1 ? ',' : ';'}${note ? ` -- ${note}` : ''}`))
line()
line("select setval(pg_get_serial_sequence('public.messages', 'seq'), (select max(seq) from public.messages));")
line()

// -- Questions, requests, knowledge -------------------------------------------------------------------------------------

section('Questions of the AI, requests for a human, what the AI learned')
insert(
  'public.escalations',
  ['id', 'shop_id', 'conversation_id', 'reason', 'created_at', 'question', 'question_translation_fr', 'question_fr', 'summary', 'city_name', 'blocked_draft', 'blocked_phrase', 'suggestions', 'proposed_scope'],
  data.escalations.map((e) => ({
    values: [
      uuidLit(id('escalation', e.id)), uuidLit(SHOP_ID), uuidLit(id('conversation', must(conversations, e.conversation_id, `escalation ${e.id}`).id)), str(e.reason), ts(e.at),
      str(e.question), str(e.translation), str(e.question_fr), str(e.summary), str(e.city),
      str(e.blocked_draft ? `${e.blocked_draft.before}${e.blocked_draft.word}${e.blocked_draft.after}` : null), str(e.blocked_draft?.word), json(e.suggestions), str(e.scope),
    ],
    note: e.id,
  })),
)
insert(
  'public.human_requests',
  ['id', 'shop_id', 'conversation_id', 'kind', 'order_id', 'status', 'created_at', 'summary', 'ai_said', 'handled_at'],
  data.human_requests.map((h) => ({
    values: [
      uuidLit(id('human-request', h.id)), uuidLit(SHOP_ID), uuidLit(id('conversation', must(conversations, h.conversation_id, `request ${h.id}`).id)), str(mapped(HUMAN_KIND, h.kind, `request ${h.id}`)),
      uuidLit(h.order_id != null ? id('order', must(orders, h.order_id, `request ${h.id}`).id) : null), str(h.done ? 'handled' : 'open'), ts(h.since), str(h.summary), str(h.ai_said), h.done ? ts(data._meta.reference_time) : 'null',
    ],
    note: h.id,
  })),
)
insert(
  'public.knowledge_entries',
  ['id', 'shop_id', 'question', 'answer', 'source_customer_id', 'uses', 'created_at'],
  data.learned_answers.map((l) => {
    const sources = l.source_customer ? customersByShortName.get(l.source_customer) ?? [] : []
    if (l.source_customer && sources.length !== 1) fail(`learned ${l.id}: ${sources.length} customers are called ${l.source_customer}`)
    return { values: [uuidLit(id('knowledge', l.id)), uuidLit(SHOP_ID), str(l.question), str(l.answer), uuidLit(sources[0] ? id('customer', sources[0].id) : null), num(l.uses), ts(l.date)], note: l.id }
  }),
)
// Listed in the order they were added: one second apart keeps the app's order.
insert(
  'public.banned_phrases',
  ['id', 'shop_id', 'phrase', 'created_at'],
  data.rules.banned.map((phrase, i) => ({ values: [uuidLit(id('banned-phrase', phrase)), uuidLit(SHOP_ID), str(phrase), ts(new Date(Date.UTC(2026, 8, 1, 9, 0, i)).toISOString())] })),
)

// -- Costs, figures, activity -------------------------------------------------------------------------------------------

section('Costs of the last 30 days, headline figures, activity feed')
const costs = data.costs.days
for (const d of costs) {
  const total = Math.round((d.ai_cost + d.whatsapp_cost + d.hosting_cost) * 100) / 100
  if (Math.abs(total - d.total) > 0.005) fail(`costs ${d.date}: parts add up to ${total}, the app shows ${d.total}`)
}
insert(
  'public.daily_stats',
  ['shop_id', 'day', 'ai_cost_dh', 'whatsapp_cost_dh', 'hosting_cost_dh', 'conversations', 'orders', 'free_percent', 'first_response_seconds', 'auto_percent'],
  costs.map((d) => ({ values: [uuidLit(SHOP_ID), day(d.date), num(d.ai_cost), num(d.whatsapp_cost), num(d.hosting_cost), num(d.conversations), num(d.orders), num(d.free_percent), num(d.first_response_seconds), num(d.auto_percent)] })),
)

const kpi = (k) => [st[k].value, st[k].delta, null]
const metrics = {
  first_response_seconds: kpi('first_response_seconds'),
  ai_handled_percent: kpi('ai_handled_percent'),
  conversion_percent: kpi('conversion_percent'),
  confirmation_percent: kpi('confirmation_percent'),
  delivery_percent: kpi('delivery_percent'),
  return_percent: kpi('return_percent'),
  revenue_today_dh: kpi('revenue_today'),
  conversations_delta_percent: [st.conversations_delta_percent, null, null],
  orders_delta_vs_yesterday: [st.orders_delta_vs_yesterday, null, null],
  free_share_percent: [st.free_share_percent, null, null],
  blocked_this_week: [st.blocked_this_week, null, null],
  blocked_top_word_count: [st.blocked_top_word_count, null, st.blocked_top_word],
  questions_asked_before: [st.questions_asked_before, null, null],
  voice_notes_transcribed: [st.voice_notes_transcribed, null, null],
  last_reply_seconds: [st.last_reply_seconds, null, null],
  ai_uptime_hours: [st.ai_uptime_hours, null, null],
}
insert('public.shop_metrics', ['shop_id', 'metric', 'value', 'delta', 'label'], Object.entries(metrics).map(([metric, [value, delta, label]]) => ({ values: [uuidLit(SHOP_ID), str(metric), num(value), num(delta), str(label)] })))

insert(
  'public.activity_events',
  ['id', 'shop_id', 'kind', 'occurred_at', 'customer_id', 'conversation_id', 'order_id', 'escalation_id', 'product_id', 'variant_id', 'amount_dh', 'word', 'remembered'],
  data.activity.map((a, i) => ({
    values: [
      uuidLit(id('activity', String(i))), uuidLit(SHOP_ID), str(snake(a.kind)), ts(a.at), uuidLit(a.customer_id ? id('customer', a.customer_id) : null),
      uuidLit(a.target_type === 'conversation' ? id('conversation', a.target_id) : null), uuidLit(a.order_id != null ? id('order', a.order_id) : a.target_type === 'order' ? id('order', a.target_id) : null),
      uuidLit(a.target_type === 'escalation' ? id('escalation', a.target_id) : null), uuidLit(a.product_id ? id('product', a.product_id) : null), uuidLit(a.metal ? variantOf(a.product_id, a.metal, `activity ${i}`) : null), num(a.amount), str(a.word), bool(a.remembered),
    ],
    note: `${a.kind} -> ${a.target_type} ${a.target_id}`,
  })),
)

line('-- Time of the last message of each customer (the 24-hour window of WhatsApp).')
line('update public.conversations c set last_customer_message_at = (select max(m.created_at) from public.messages m where m.conversation_id = c.id and m.shop_id = c.shop_id and m.sender = \'customer\');')
line()

// -- Counts the database must match -------------------------------------------------------------------------------------

const counts = data._meta.counts
const expected = {
  products: data.products.length, variants: variants.size, packs: data.packs.length, offers: data.offers.length, ads: data.ads.length, cities: data.cities.length,
  couriers: data.couriers.length, customers: data.customers.length, orders: data.orders.length, order_items: itemRows.length, order_events: eventRows.length,
  conversations: data.conversations.length, messages: messageRows.length, escalations: data.escalations.length, human_requests: data.human_requests.length,
  learned_answers: data.learned_answers.length, banned_phrases: data.rules.banned.length, cost_days: costs.length, activity: data.activity.length,
}
for (const [key, value] of Object.entries(expected)) if (counts[key] != null && counts[key] !== value) fail(`count ${key}: the JSON says ${counts[key]}, the builder has ${value}`)

const sql = `${out.join('\n')}\n`
if (process.argv.includes('--check')) {
  if (!existsSync(outputPath) || readFileSync(outputPath, 'utf8') !== sql) {
    console.error('supabase/seed.sql is not up to date: run node tools/db/build-seed.mjs')
    process.exit(1)
  }
  console.log('supabase/seed.sql is up to date')
} else {
  writeFileSync(outputPath, sql)
  console.log(`wrote supabase/seed.sql (${sql.split('\n').length} lines): ${Object.entries(expected).map(([k, v]) => `${v} ${k}`).join(', ')}`)
}
