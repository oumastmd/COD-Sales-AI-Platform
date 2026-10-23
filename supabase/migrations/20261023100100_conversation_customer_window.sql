-- Time of the customer's last message: WhatsApp lets the shop answer freely only within 24 hours of it (after that, only an
-- approved template). Kept by the API when a message arrives.
alter table public.conversations add column last_customer_message_at timestamptz;
comment on column public.conversations.last_customer_message_at is 'When the customer last wrote. The 24-hour customer service window ends 24 h later; null if she never wrote.';

update public.conversations c
set last_customer_message_at = (select max(m.created_at) from public.messages m where m.conversation_id = c.id and m.shop_id = c.shop_id and m.sender = 'customer');
