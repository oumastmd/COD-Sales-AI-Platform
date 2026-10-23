# Correspondance application ↔ base de données

> Version 1.0 — 22 octobre 2026
> Pour brancher plus tard l'application Flutter sur la base ([database.md](database.md)). Document de travail issu de la relecture « adéquation avec l'application » : les tableaux sont écrits en anglais (ce sont des noms de champs et de colonnes).

## Écarts depuis cette relecture

Le schéma a été corrigé après la relecture. Là où un tableau ci-dessous dit autre chose, c'est le schéma (`supabase/migrations/`) qui a raison :

| Tableau | Maintenant |
|---|---|
| `products.cost_price_dh` | Supprimée (prix d'achat : table réservée aux admins, quand la fonction arrivera) |
| `knowledge_entries.embedding`, `embedding_model` | Déplacés dans `knowledge_embeddings` (réservé au backend) ; suppression d'une réponse = `active = false` |
| `customers.phone` | Facultatif, format E.164 ; l'identité est `wa_id`. Le destinataire d'une livraison est sur la commande (`recipient_name`, `recipient_phone`) |
| `orders` | `city_name` facultatif pour un brouillon ; `offer_id`, `discount_dh` ; total = sous-total − remise + livraison |
| `order_items`, `order_events` | `position` (ordre des lignes), `product_id` ; `seq` (ordre des événements) |
| `messages` | Types `video`, `location`, `unsupported` ; `seq` sert aussi de graine à l'onde d'un vocal (le seed y met le numéro `m<N>` du prototype) ; le `payload` d'une ligne système porte `order_number` en plus de `order_id` |
| `messages.wa_message_id` | Contrainte unique simple `(shop_id, wa_message_id)` : un upsert peut la viser |
| `sort_order` | Sans valeur par défaut : déclencheur (haut de liste pour bijoux et packs, bas pour villes et livreurs) |
| `conversation_language` | Ajout de `english` ; `conversations.summary` |
| Stock | `variants.stock` n'est plus écrit directement : `public.adjust_stock(variante, delta)` |
| Droits d'écriture | Limités par colonnes (voir database.md §4) ; `shops` : le nom seulement |


## A. Dart model/field -> table.column (read path)

`(no Dart)` = SQL column the app does not carry today. uuid replaces every string id ('c1', 'p1', 'k13', 'e2', 'L1', 'h1', 'cr1', 'ad1', 'o1', 'm5', 'p1-gold-52'); the only int id is Order.id = orders.number.

| Dart | table.column | note |
|---|---|---|
| **AiSettings** | | |
| shopName | shops.name | 1..80 chars |
| tone / emojis / paused | shop_settings.ai_tone / use_emojis / ai_paused | |
| quietHoursOn | shop_settings.quiet_hours_enabled | |
| quietStartHour / quietEndHour | shop_settings.quiet_start / quiet_end (time) | JSON "23:00:00": hour = first 2 chars; write 'HH:00' |
| fallbackMinutes / parcelOpeningAllowed | shop_settings.fallback_minutes / parcel_opening_allowed | UI offers 5,15,30,60 |
| notifyQuestions / Orders / Budget / EveningRecap | shop_settings.notify_questions / notify_orders / notify_budget / notify_evening_recap | |
| (no Dart) | shops.timezone, shops.last_order_number, profiles.display_name | greeting 'Salma' is in the ARB |
| **ShopRules** | | |
| quality | shop_settings.quality_sheet | <= 1000 (UI limit 1000) |
| returnPolicy | shop_settings.return_policy | <= 2000 (UI has no limit) |
| banned (List<String>) | banned_phrases.phrase, one row per phrase, ORDER BY created_at, id | unique lower(btrim(phrase)); language: no Dart |
| **Customer** | | |
| id / name / avatarHue | customers.id / name / avatar_hue | |
| city | customers.city | nullable in SQL |
| phone | customers.phone | stored '+212661234567', shown '+212 661 23 45 67' (format in mapper) |
| firstName / shortName / initials | derived from name (Dart getters) | |
| (no Dart) | customers.wa_id, notes | |
| **Product** | | |
| id / name / category / bestSeller / description | products.id / name / category / best_seller / description | |
| price | products.price_dh numeric(10,2) | |
| altNames / points | products.alt_names / selling_points | |
| video (Duration?) | products.video_seconds | video_path: no Dart |
| metals | derived: distinct variants.metal, enum order gold<silver<rose | verified identical |
| variants | variants where product_id ORDER BY metal, size_label | verified identical |
| totalStock / outOfStockCount / missingPhotoCount | derived: sum(stock) / count(stock=0) / count(photo_path is null) | |
| (no Dart) | products.cost_price_dh, active, sort_order | |
| **Variant** | | |
| id / metal / size / stock | variants.id / metal / size_label / stock | unique (product, metal, size_label) nulls not distinct |
| hasPhoto | derived: photo_path is not null | path = <shop>/<product>/<variant>.jpg in bucket product-media |
| **Ad** | | |
| id / name / network / format | ads.id / name / network / format | |
| date | ads.launched_on (date) | |
| productId / metal | ads.product_id / metal | nullable in SQL |
| (no Dart) | ads.external_id | |
| **Pack** | | |
| name / composition / price / category / masculineName | packs.name / composition / price_dh / category / masculine_name | |
| soldThisMonth | packs.sold_this_month | null = new |
| separatePrice | derived: sum(pack_items.quantity * products.price_dh) | demo: 278, 377, 258 verified |
| isNew | derived from created_at | |
| (no Dart) | packs.id, active, sort_order, pack_items(product_id, quantity) | Duo Soleil = 2 x p1 |
| **Offer** | | |
| id / name / kind / active | offers.id / name / kind / active | |
| from / to | offers.starts_on / ends_on (date, inclusive) | |
| isPast / isScheduled | derived: ends_on < today / starts_on > today (shop-local) | state = past, scheduled, running, off |
| (no Dart) | offers.min_quantity, discount_percent, special_price_dh, target_product_id | required when active (F1) |
| **City** | | |
| name / altNames / fee / deliveryHours / served | cities.name / alt_names / fee_dh / delivery_hours / served | repository keys by name today: unique lower(name) |
| isNew | derived from created_at | |
| (no Dart) | cities.id, sort_order | |
| **Courier** | | |
| id / name / active | couriers.id / name / active | |
| contact / phone / cities | couriers.contact_name / phone (E.164) / served_cities (text[]) | cities may be absent from the delivery table |
| **Order** | | |
| id (int) | orders.number | uuid orders.id hidden in the repository |
| customerId / adId / courierId | orders.customer_id / ad_id / courier_id | |
| status / createdAt / note / address | orders.status / created_at / note / address | |
| fee / total | orders.delivery_fee_dh / total_dh | subtotal_dh = total - fee (no Dart) |
| aiCost | orders.cost_dh | UI splits 30/70 itself |
| quantity | derived: sum(order_items.quantity) | |
| items | order_items ORDER BY position (to add, F6) | |
| events | order_events ORDER BY created_at, seq (to add, F6) | |
| (no Dart) | orders.city_id, city_name | UI uses customer.city today |
| **OrderItem** | | |
| productId | derived: order_items.variant_id -> variants.product_id | null for pack lines / deleted variants |
| metal / size / quantity | order_items.metal / size_label / quantity | |
| (no Dart) | order_items.unit_price_dh, product_name, pack_id | F7 |
| **OrderEvent** | | |
| actor / kind / at / courierId / amount / status / note | order_events.actor / kind / created_at / courier_id / amount_dh / to_status / note | from_status: no Dart |
| **Conversation** | | |
| id / customerId / mode / language / adId / cost / freeUntil / lastActivityAt | conversations.id / customer_id / mode / language / ad_id / cost_dh / free_until / last_activity_at | |
| unread | conversations.unread_count | |
| orderId (int?) | conversations.active_order_id -> orders.number | |
| messages | messages WHERE conversation_id ORDER BY created_at, seq | page it (F5) |
| **Message** | | |
| id | messages.id (uuid); waveform seed = messages.seq | |
| sender / at | messages.sender / created_at | |
| TextMessage text / translation / why / status / relayed / original / template | body / translation_fr / why (text[]) / status / relayed / original_body / is_template | |
| VoiceMessage duration / transcript / translation | duration_seconds / transcript / translation_fr | |
| ImageMessage productId / metal / caption / why / status | product_id / metal / body / why / status | |
| RecapMessage lines / total / address / question | payload.lines[{label,amount}] / payload.total / address / question | strings exactly as sent to the customer |
| RecapMessage why / status | why / status | |
| SystemMessage event | system_event | |
| SystemMessage adId / reason / orderId / orderStatus / word / requestKind | payload.ad_id / reason / order_number (recommended) / order_status / word / request_kind | F10 |
| (no Dart) | messages.wa_message_id, media_path, cost_dh, pricing_category, billable, kind | kind = which sealed subclass |
| **Escalation** | | |
| id / reason / at / question / questionFr / summary | escalations.id / reason / created_at / question / question_fr / summary | open only: status = 'open' |
| translation | escalations.question_translation_fr | |
| conversationId | conversation_id; 'sandbox' <=> from_sandbox = true and conversation_id null | |
| suggestions [{text, adapted}] | escalations.suggestions (jsonb array) | |
| scope | escalations.proposed_scope | |
| city | escalations.city_name | |
| blockedDraft (before, word, after) | derived: split blocked_draft on blocked_phrase (case-insensitive) | |
| (no Dart) | status, answer_text, answer_scope, answered_at, answered_by | |
| **HumanRequest** | | |
| id / conversationId / kind / since / summary / aiSaid | human_requests.id / conversation_id / kind / created_at / summary / ai_said | |
| orderId (int) | human_requests.order_id -> orders.number | nullable in SQL |
| done | status = 'handled' (+ handled_at, handled_by) | |
| **LearnedAnswer** | | |
| id / question / answer / uses | knowledge_entries.id / question / answer / uses | never select embedding |
| sourceCustomer | derived: shortName of customers via source_customer_id | |
| date | knowledge_entries.created_at | |
| isNew | derived from created_at | |
| (no Dart) | active, embedding, embedding_model, source_escalation_id | |
| **DayStats / CostLedger** | | |
| date | daily_stats.day (shop-local date) | |
| aiCost / whatsappCost / hostingCost / total | ai_cost_dh / whatsapp_cost_dh / hosting_cost_dh / total_cost_dh (generated) | |
| conversations / orders / freePercent / firstResponseSeconds / autoPercent | conversations / orders / free_percent / first_response_seconds / auto_percent | |
| days | last 30 rows | oldest first |
| extraToday | not stored: folded into today's row by the roll-up | |
| monthDays / monthTotal | derived | window from least(first of month, today-29) |
| **ShopStats (Kpi value, delta)** | shop_metrics(metric, value, delta, label) | |
| firstResponseSeconds / aiHandledPercent / conversionPercent / confirmationPercent / deliveryPercent / returnPercent / revenueToday | metrics first_response_seconds / ai_handled_percent / conversion_percent / confirmation_percent / delivery_percent / return_percent / revenue_today_dh | value + delta |
| conversationsDeltaPercent / ordersDeltaVsYesterday / freeSharePercent / blockedThisWeek / questionsAskedBefore / voiceNotesTranscribed / lastReplySeconds / aiUptimeHours | conversations_delta_percent / orders_delta_vs_yesterday / free_share_percent / blocked_this_week / questions_asked_before / voice_notes_transcribed / last_reply_seconds / ai_uptime_hours | value |
| blockedTopWordCount + blockedTopWord | blocked_top_word_count (value) + its label | |
| monthlyBudget / budgetAlertPercent / costPerOrderGoal | shop_settings.monthly_budget_dh / budget_alert_percent / cost_per_order_goal_dh | not in shop_metrics |
| **Activity** | | |
| kind / at / customerId / orderId / amount / word / productId / metal / remembered | activity_events.kind / occurred_at / customer_id / order_id (-> number) / amount_dh / word / product_id / metal / remembered | |
| target (NavTarget) | derived: escalation_id -> EscalationTarget, else conversation_id -> ConversationTarget, else order_id -> OrderTarget | fill the right FK per kind |

## B. Dart enum -> SQL enum

Rule: camelCase -> snake_case, except the two marked !.

| Dart enum | SQL type | values (Dart -> SQL) |
|---|---|---|
| OrderStatus | order_status | newOrder -> new !, toValidate -> to_validate, confirmed, preparing, shipped, delivered, paid, unreachable, postponed, cancelled, returned, duplicate |
| OrderActor | order_actor | ai, seller, courier, customer (SQL also has system; add to Dart) |
| OrderEventKind | order_event_kind | created, validated, courierAssignedPreparing -> courier_assigned_preparing, pickedUp -> picked_up, delivered, paymentCollected -> payment_collected, note, duplicateCheck -> duplicate_check, statusChanged -> status_changed, courierAssigned -> courier_assigned, createdManually -> created_manually |
| ConversationMode | conversation_mode | ai, seller, waiting, toHandle -> to_handle |
| ConversationLanguage | conversation_language | darijaLatin -> darija_latin, darijaArabic -> darija_arabic, french |
| MessageSender | message_sender | customer, ai, seller, system |
| DeliveryStatus | delivery_status | sent, delivered, read, failed |
| SystemEvent | system_event | adArrival -> ad_arrival, escalated, awaitingPhone -> awaiting_phone, incompleteDetails -> incomplete_details, takenOver -> taken_over, handedBack -> handed_back, orderCreated -> order_created, replyBlocked -> reply_blocked, routedToHuman -> routed_to_human |
| (Message subclasses) | message_kind | TextMessage -> text, VoiceMessage -> voice, ImageMessage -> image, RecapMessage -> recap, SystemMessage -> system |
| EscalationReason | escalation_reason | unknown, city, blocked, complaint |
| (open filter) | escalation_status | open, answered, dismissed: the app only lists open |
| AnswerScope | answer_scope | general, particular |
| HumanRequestKind | human_request_kind | complaint, exchange, productReturn -> return ! |
| HumanRequest.done | human_request_status | false -> open, true -> handled |
| Metal | metal | gold, silver, rose |
| ProductCategory | product_category | ring, necklace, bracelet, earrings, jewelrySet -> jewelry_set, bangle |
| AdNetwork / AdFormat | ad_network / ad_format | instagram, facebook / story, reel, post |
| OfferKind | offer_kind | freeShipping -> free_shipping, secondHalfPrice -> second_half_price, specialPrice -> special_price |
| ActivityKind | activity_kind | orderAwaitingPhone -> order_awaiting_phone, aiAsked -> ai_asked, orderToValidate -> order_to_validate, replyBlocked -> reply_blocked, photoSent -> photo_sent, sellerAnswered -> seller_answered, sellerValidated -> seller_validated |
| AiTone | ai_tone | mirror, warm, sober |
| (no Dart) | member_role | owner, admin, agent |

## C. Repository method -> read source / write path

| method | read / write |
|---|---|
| ActivityRepository.watchActivity | activity_events + customers/orders/products joins, ORDER BY occurred_at DESC LIMIT 5 (home) |
| CatalogRepository.watchProducts / watchPacks / watchOffers / watchAds | products+variants (embed), packs+pack_items(products), offers, ads; direct RLS reads |
| saveProduct | UPDATE products (direct, RLS) |
| adjustStock | UPDATE variants.stock: RPC adjust_stock(variant, delta) (atomic, clamp 0) |
| addPhoto | Storage upload product-media/<shop>/<product>/<variant>.jpg + UPDATE variants.photo_path |
| addVariant | INSERT variants (unique metal+size, F9e) |
| createProduct | INSERT products (+ one variant gold/null); newest on top (F8) |
| setOfferActive / createOffer | UPDATE / INSERT offers (CHECK, F1) |
| createPack | INSERT packs + pack_items (RPC recommended, composition = names joined by ' + ') |
| CityRepository.watchCities / addCity / setServed / setFee | cities direct (key by id or lower(name)); new city appended (F8) |
| ConversationRepository.watchConversations | summary query (section E) + realtime on conversations/messages; no embedded messages (F5) |
| markRead | API (no UPDATE grant) |
| sendMessage / takeOver / handBack | API (WhatsApp send; mode; system message taken_over / handed_back) |
| CourierRepository.watchCouriers / setActive / addCourier | couriers direct; normalise phone (F9d) |
| CustomerRepository.watchCustomers | customers embedded in conversation/order queries, not a global list |
| EscalationRepository.watchEscalations | escalations WHERE status='open' ORDER BY created_at ASC |
| addEscalation (sandbox) | API POST /sandbox creates the row with from_sandbox = true |
| answer | API POST /escalations/:id/answer: escalations (status, answer_*), messages (relayed, last_activity_at NOT bumped), knowledge_entries if general, cities if cityToAdd, activity_events seller_answered, conversations.mode |
| watchHumanRequests / markHandled | human_requests WHERE status='open' ORDER BY created_at DESC / API (status, handled_at, conversations.mode = 'ai') |
| KnowledgeRepository.watchLearned | knowledge_entries WHERE active ORDER BY created_at DESC (explicit columns) |
| updateAnswer / deleteAnswer / restoreAnswer | UPDATE answer / UPDATE active=false / UPDATE active=true |
| watchRules / saveRules | shop_settings (quality_sheet, return_policy) + banned_phrases; save = update + diff |
| OrderRepository.watchOrders | orders+customers+order_items(variants)+order_events, newest first, paged per status |
| validate / undoValidation / setStatus / assignCourier / createManualOrder | API (setStatus assigns courier = first active courier by sort_order whose served_cities contains orders.city_name, else the last; createManualOrder finds-or-creates the customer by phone: unique (shop_id, phone) differs from the mock which always creates one) |
| SettingsRepository.watchSettings / saveSettings | shops.name + shop_settings; save = 2 updates (RPC) |
| StatsRepository.watchCosts / watchShopStats | daily_stats last 30 days; shop_metrics + shop_settings |

## D. Ordering rules (read side)

| list | ORDER BY | index / note |
|---|---|---|
| conversations | last_activity_at DESC, id | conversations_shop_activity_idx; no ties in demo |
| thread | created_at, seq (page: DESC then reverse) | messages_conversation_idx backward |
| orders (board, list) | created_at DESC, number DESC | orders_shop_created_idx / orders_shop_status_idx |
| validation queue | status='to_validate' ORDER BY created_at ASC; 'later' orders and focus are client state | |
| escalations (open) | created_at ASC | escalations_shop_status_idx |
| human requests (open) | created_at DESC | human_requests_shop_status_idx |
| learned | created_at DESC | knowledge_entries_shop_idx |
| products, packs | sort_order, created_at DESC, id (new on top, F8) | |
| cities, couriers | sort_order, created_at, id (new at end, F8) | courier order also decides auto-assignment |
| offers | created_at DESC (seed descending to keep o1,o2,o3) | no sort_order |
| ads | launched_on DESC | |
| banned phrases | created_at, id | |
| variants | metal (enum), size_label | text sort is fine for 52..58 and 40..50 cm |
| order lines / order events | position / created_at, seq | F6 |
| activity | occurred_at DESC LIMIT 5 | activity_events_shop_idx |
| top costly conversations | cost_dh DESC, last_activity_at DESC WHERE free_until is null (ties exist: 0.44 twice) | |

## E. Screen SELECTs (all executed on the local DB, with RLS)

```sql
-- conversations page (30), preview = last non-system message, else last message
select c.id, c.mode, c.unread_count, c.language, c.last_activity_at, c.cost_dh, c.free_until,
       cu.name, cu.city, cu.avatar_hue, a.name ad_name, o.number order_number, o.status order_status,
       coalesce(sp.kind, ly.kind) last_kind, coalesce(sp.sender, ly.sender) last_sender,
       coalesce(sp.body, ly.body) last_body, coalesce(sp.duration_seconds, ly.duration_seconds) last_seconds, ly.system_event
from conversations c
join customers cu on cu.id = c.customer_id and cu.shop_id = c.shop_id
left join ads a on a.id = c.ad_id and a.shop_id = c.shop_id
left join orders o on o.id = c.active_order_id and o.shop_id = c.shop_id
left join lateral (select kind, sender, body, duration_seconds from messages m where m.conversation_id = c.id and m.shop_id = c.shop_id and m.kind <> 'system' order by m.created_at desc, m.seq desc limit 1) sp on true
left join lateral (select kind, sender, body, duration_seconds, system_event from messages m where m.conversation_id = c.id and m.shop_id = c.shop_id order by m.created_at desc, m.seq desc limit 1) ly on sp.kind is null
where c.shop_id = $1 order by c.last_activity_at desc, c.id limit 30;   -- 0.29 ms at 20 000 conversations
-- filter counters, one pass
select count(*) total, count(*) filter (where unread_count>0) unread, count(*) filter (where mode='waiting') waiting, count(*) filter (where mode='to_handle') to_handle,
       count(*) filter (where active_order_id is not null) with_order, count(*) filter (where mode='seller') seller, count(*) filter (where mode='ai') ai
from conversations where shop_id = $1;
-- thread (last 50, reverse in Dart); select seq for the waveform
select id, kind, sender, created_at, seq, body, translation_fr, duration_seconds, transcript, product_id, metal, why, status, relayed, original_body, is_template, system_event, payload
from messages where conversation_id = $2 and shop_id = $1 order by created_at desc, seq desc limit 50;
-- validation screen: same with limit 9
-- orders board: counts per column, then a page per status
select status, count(*), sum(total_dh) from orders where shop_id = $1 group by status;
select o.number, o.status, o.created_at, o.total_dh, o.city_name, cu.name, cu.avatar_hue
from orders o join customers cu on cu.id = o.customer_id and cu.shop_id = o.shop_id
where o.shop_id = $1 and o.status = $2 order by o.created_at desc, o.number desc limit 50;
-- order detail by number (+ items with product via variant, history, other orders of the customer)
select o.*, (select jsonb_agg(jsonb_build_object('name', i.product_name, 'metal', i.metal, 'size', i.size_label, 'qty', i.quantity, 'unit', i.unit_price_dh, 'product_id', v.product_id) order by i.position)
             from order_items i left join variants v on v.id = i.variant_id and v.shop_id = i.shop_id where i.order_id = o.id and i.shop_id = o.shop_id) items,
       (select count(*) from orders x where x.customer_id = o.customer_id and x.shop_id = o.shop_id and x.id <> o.id) others,
       (select count(*) from orders x where x.customer_id = o.customer_id and x.shop_id = o.shop_id and x.status in ('delivered','paid')) delivered
from orders o where o.shop_id = $1 and o.number = $2;
select * from order_events where order_id = $3 and shop_id = $1 order by created_at desc, seq desc;
-- home counters (one round trip)
select (select count(*) from conversations where shop_id=$1 and mode='ai') ai_convs,
       (select count(*) from escalations where shop_id=$1 and status='open') questions,
       (select count(*) from orders where shop_id=$1 and status='to_validate') to_validate,
       (select coalesce(sum(total_dh),0) from orders where shop_id=$1 and status='to_validate') to_validate_total,
       (select count(*) from human_requests where shop_id=$1 and status='open') requests,
       (select count(*) from knowledge_entries where shop_id=$1 and active) learned,
       (select count(*) from conversations where shop_id=$1 and unread_count>0) unread,
       (select count(*) from variants where shop_id=$1 and (stock=0 or photo_path is null)) catalog_alerts;
-- activity (5) with customer short name and order number
select a.kind, a.occurred_at, cu.name, o.number, a.amount_dh, a.word, a.product_id, a.metal, a.remembered, a.conversation_id, a.escalation_id
from activity_events a left join customers cu on cu.id=a.customer_id and cu.shop_id=a.shop_id left join orders o on o.id=a.order_id and o.shop_id=a.shop_id
where a.shop_id=$1 order by a.occurred_at desc limit 5;
-- costs: 30 days + month window, and the 3 costly conversations outside a free window
select day, ai_cost_dh, whatsapp_cost_dh, hosting_cost_dh, total_cost_dh, conversations, orders, free_percent, first_response_seconds, auto_percent
from daily_stats where shop_id=$1 and day >= least(date_trunc('month', $2::date)::date, $2::date - 29) order by day;
select c.id, cu.name, cu.city, c.cost_dh from conversations c join customers cu on cu.id=c.customer_id and cu.shop_id=c.shop_id
where c.shop_id=$1 and (c.free_until is null or c.free_until <= now()) order by c.cost_dh desc, c.last_activity_at desc limit 3;
-- stats: headline figures
select metric, value, delta, label from shop_metrics where shop_id=$1;
select monthly_budget_dh, budget_alert_percent, cost_per_order_goal_dh from shop_settings where shop_id=$1;
-- catalog: one row per jewel with its variants
select p.id, p.name, p.category, p.price_dh, p.best_seller, p.video_seconds, p.alt_names, p.selling_points, p.description,
       (select jsonb_agg(jsonb_build_object('id', v.id, 'metal', v.metal, 'size', v.size_label, 'stock', v.stock, 'has_photo', v.photo_path is not null) order by v.metal, v.size_label)
        from variants v where v.product_id=p.id and v.shop_id=p.shop_id) variants
from products p where p.shop_id=$1 order by p.sort_order, p.created_at desc;
-- packs (separate price) / offers (state)
select k.id, k.name, k.composition, k.price_dh, coalesce(sum(i.quantity*pr.price_dh),0) separate_price, k.sold_this_month
from packs k left join pack_items i on i.pack_id=k.id and i.shop_id=k.shop_id left join products pr on pr.id=i.product_id and pr.shop_id=i.shop_id
where k.shop_id=$1 group by k.id order by k.sort_order, k.created_at desc;
select *, case when ends_on < $2 then 'past' when starts_on > $2 then 'scheduled' when active then 'running' else 'off' end state from offers where shop_id=$1 order by created_at desc;
```
