-- Clickable choices the shop sends (menus of offers, categories, products; the order to confirm), and the setting that turns them on.
-- The content of a menu is built by the server from the catalog (names, prices): the model only chooses which menu to show.

comment on type public.message_kind is
  'text, voice, image, video, location: what WhatsApp carries; unsupported: a type the app cannot show (stored so no message is lost); recap: the order summary the AI sends; choices: clickable buttons or a list sent by the shop (payload.choices); system: a line the app writes between messages.';

create or replace function app.valid_message_payload(kind public.message_kind, event public.system_event, payload jsonb) returns boolean
language sql immutable parallel safe set search_path = ''
as $$
  select coalesce(
    case kind
      when 'recap' then
        jsonb_typeof(payload -> 'lines') = 'array' and jsonb_typeof(payload -> 'total') = 'string'
        and jsonb_typeof(payload -> 'address') = 'string' and jsonb_typeof(payload -> 'question') = 'string'
      when 'choices' then
        payload -> 'choices' ->> 'type' in ('buttons', 'list')
        and jsonb_typeof(payload -> 'choices' -> 'items') = 'array'
        and jsonb_array_length(payload -> 'choices' -> 'items') between 1 and 10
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

alter table public.shop_settings add column quick_replies_enabled boolean not null default true;
comment on column public.shop_settings.quick_replies_enabled is 'Clickable menus in the conversation (offers, categories, products, order to confirm). Off: text only.';

-- Choices are sent by the shop (the AI, or the seller later), with the text above the buttons.
alter table public.messages drop constraint messages_kind_check;
alter table public.messages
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
        when 'choices' then sender in ('ai', 'seller') and body is not null
        when 'system' then sender = 'system' and system_event is not null
      end,
      false
    )
  );
