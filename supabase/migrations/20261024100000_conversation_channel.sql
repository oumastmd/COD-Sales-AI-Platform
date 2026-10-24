-- The WhatsApp number a conversation happens on: replies leave from the number the customer wrote to, not from "an active
-- number of the shop". Null for the sandbox and for conversations that never received a webhook (sending then falls back to
-- the shop's only active number).

alter table public.conversations add column channel_id uuid;
alter table public.conversations
  add constraint conversations_channel_fk foreign key (channel_id, shop_id) references public.whatsapp_channels (id, shop_id)
  on delete set null (channel_id);
comment on column public.conversations.channel_id is 'The WhatsApp number the customer wrote to; replies are sent from it.';

-- Conversations that exist already: the shop's number, when it has exactly one.
update public.conversations c set channel_id = ch.id
from public.whatsapp_channels ch
where ch.shop_id = c.shop_id and c.is_sandbox = false
  and (select count(*) from public.whatsapp_channels x where x.shop_id = c.shop_id) = 1;
