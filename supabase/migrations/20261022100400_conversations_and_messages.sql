-- WhatsApp conversations and their messages. Written by the API (webhook, AI, seller actions); the app reads them live.

create type public.conversation_mode as enum ('ai', 'seller', 'waiting', 'to_handle');
comment on type public.conversation_mode is
  'Who answers the customer: ai (on its own), seller (took over), waiting (the AI asked the seller), to_handle (sent to « À traiter par un humain »).';

create type public.conversation_language as enum ('darija_latin', 'darija_arabic', 'french', 'english');

create type public.message_kind as enum ('text', 'voice', 'image', 'video', 'location', 'unsupported', 'recap', 'system');
comment on type public.message_kind is
  'text, voice, image, video, location: what WhatsApp carries; unsupported: a type the app cannot show (stored so no message is lost); recap: the order summary the AI sends; system: a line the app writes between messages.';
create type public.message_sender as enum ('customer', 'ai', 'seller', 'system');
create type public.delivery_status as enum ('sent', 'delivered', 'read', 'failed');

create type public.system_event as enum (
  'ad_arrival', 'escalated', 'awaiting_phone', 'incomplete_details', 'taken_over', 'handed_back',
  'order_created', 'reply_blocked', 'routed_to_human'
);

-- What a message must carry in its payload, by kind (and, for a system line, by event).
create function app.valid_message_payload(kind public.message_kind, event public.system_event, payload jsonb) returns boolean
language sql immutable parallel safe set search_path = ''
as $$
  select coalesce(
    case kind
      when 'recap' then
        jsonb_typeof(payload -> 'lines') = 'array' and jsonb_typeof(payload -> 'total') = 'string'
        and jsonb_typeof(payload -> 'address') = 'string' and jsonb_typeof(payload -> 'question') = 'string'
      when 'location' then jsonb_typeof(payload -> 'latitude') = 'number' and jsonb_typeof(payload -> 'longitude') = 'number'
      when 'system' then
        case event
          when 'ad_arrival' then jsonb_typeof(payload -> 'ad_id') = 'string'
          when 'awaiting_phone' then jsonb_typeof(payload -> 'order_number') = 'number'
          when 'incomplete_details' then jsonb_typeof(payload -> 'order_number') = 'number'
          when 'order_created' then jsonb_typeof(payload -> 'order_number') = 'number'
          when 'reply_blocked' then jsonb_typeof(payload -> 'word') = 'string'
          when 'escalated' then jsonb_typeof(payload -> 'reason') = 'string'
          when 'routed_to_human' then jsonb_typeof(payload -> 'request_kind') = 'string'
          else true
        end
      else true
    end,
    false
  )
$$;
revoke all on function app.valid_message_payload(public.message_kind, public.system_event, jsonb) from public;
grant execute on function app.valid_message_payload(public.message_kind, public.system_event, jsonb) to authenticated, service_role;

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  customer_id uuid not null,
  mode public.conversation_mode not null default 'ai',
  -- Messages from the customer the seller has not seen yet.
  unread_count integer not null default 0 check (unread_count >= 0),
  -- The ad the customer came from.
  ad_id uuid,
  language public.conversation_language not null default 'french',
  -- The order being taken or just taken in this conversation.
  active_order_id uuid,
  -- Running summary of the conversation, kept by the AI for its prompt.
  summary text check (char_length(summary) <= 4000),
  -- What the conversation cost so far (AI and WhatsApp), in dirhams; 0 inside the free window.
  cost_dh numeric(10, 4) not null default 0 check (cost_dh >= 0),
  -- End of the free WhatsApp window opened by the ad, if any.
  free_until timestamptz,
  -- Time shown in the list, which is sorted on it. Only messages written in the conversation move it:
  -- the order confirmation and relayed answers do not.
  last_activity_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, shop_id),
  -- One conversation per customer (WhatsApp only for now).
  unique (shop_id, customer_id),
  constraint conversations_customer_fk foreign key (customer_id, shop_id) references public.customers (id, shop_id) on delete cascade,
  constraint conversations_ad_fk foreign key (ad_id, shop_id) references public.ads (id, shop_id) on delete set null (ad_id),
  constraint conversations_order_fk foreign key (active_order_id, shop_id) references public.orders (id, shop_id) on delete set null (active_order_id)
);
comment on table public.conversations is 'One WhatsApp conversation per customer.';
create index conversations_shop_activity_idx on public.conversations (shop_id, last_activity_at desc);
create index conversations_shop_mode_idx on public.conversations (shop_id, mode);
create index conversations_ad_idx on public.conversations (ad_id, shop_id) where ad_id is not null;
create index conversations_order_idx on public.conversations (active_order_id, shop_id) where active_order_id is not null;
create trigger conversations_touch_updated_at before update on public.conversations for each row execute function app.touch_updated_at();

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops (id) on delete cascade,
  conversation_id uuid not null,
  kind public.message_kind not null,
  sender public.message_sender not null,
  created_at timestamptz not null default now(),
  -- Tie-breaker for messages written within the same instant: the order they were stored in.
  seq bigint generated always as identity,
  -- WhatsApp message id (`wamid`): a webhook received twice is stored once (insert ... on conflict (shop_id, wa_message_id)).
  wa_message_id text,
  -- Delivery ticks of an outgoing message; null for incoming ones.
  status public.delivery_status,
  -- text: the message; image, video: its caption.
  body text check (char_length(body) <= 4096),
  -- French translation of a darija or Arabic message (text and voice).
  translation_fr text check (char_length(translation_fr) <= 4096),
  -- voice: length and transcription in the customer's language; both are filled by the transcription job after the message
  -- is stored.
  duration_seconds integer check (duration_seconds > 0),
  transcript text check (char_length(transcript) <= 4096),
  -- Audio, photo or video file (Storage path `<shop_id>/...` in the chat-media bucket).
  media_path text,
  -- image sent by the AI: the jewel and finish whose real photo was sent.
  product_id uuid,
  metal public.metal,
  -- « Pourquoi cette réponse »: the lines explaining an AI message.
  why text[] not null default '{}' check (cardinality(why) <= 20),
  -- The seller's answer adapted by the AI to the customer's language; original_body is what the seller wrote.
  relayed boolean not null default false,
  original_body text check (char_length(original_body) <= 4096),
  -- Sent with an approved WhatsApp template (order confirmation).
  is_template boolean not null default false,
  -- system: what happened (ad_arrival, escalated...).
  system_event public.system_event,
  -- recap: {"lines": [{"label", "amount"}], "total", "address", "question"}.
  -- location: {"latitude", "longitude"}.
  -- system: the references of the event {"ad_id", "reason", "order_id", "order_number", "order_status", "word", "request_kind"}.
  payload jsonb not null default '{}',
  -- What WhatsApp charged for this message (from the status webhook) and why.
  cost_dh numeric(10, 5) check (cost_dh >= 0),
  pricing_category text,
  billable boolean,
  unique (id, shop_id),
  -- A webhook received twice is stored once. A plain constraint (not a partial index) so that an upsert can target it.
  unique (shop_id, wa_message_id),
  constraint messages_media_path_check check (app.path_in_shop(media_path, shop_id)),
  constraint messages_conversation_fk foreign key (conversation_id, shop_id) references public.conversations (id, shop_id) on delete cascade,
  constraint messages_product_fk foreign key (product_id, shop_id) references public.products (id, shop_id) on delete set null (product_id),
  constraint messages_kind_check check (
    coalesce(
      case kind
        when 'text' then sender in ('customer', 'ai', 'seller') and body is not null
        -- A voice note is stored before it is transcribed: duration and transcript come later.
        when 'voice' then sender = 'customer'
        when 'image' then sender in ('customer', 'ai', 'seller') and (sender <> 'ai' or metal is not null)
        when 'video' then sender in ('customer', 'ai', 'seller')
        when 'location' then sender = 'customer'
        when 'unsupported' then sender = 'customer'
        when 'recap' then sender = 'ai'
        when 'system' then sender = 'system' and system_event is not null
      end,
      false
    )
  ),
  constraint messages_payload_check check (app.valid_message_payload(kind, system_event, payload)),
  constraint messages_system_event_check check ((kind = 'system') = (system_event is not null))
);
comment on table public.messages is 'Every message of a conversation: text, voice note (with transcription), photo, video, location, order summary or system line.';
create index messages_conversation_idx on public.messages (conversation_id, shop_id, created_at, seq);
create index messages_shop_created_idx on public.messages (shop_id, created_at desc);
create index messages_product_idx on public.messages (product_id, shop_id) where product_id is not null;

call app.secure_table('public.conversations');
call app.secure_table('public.messages');
