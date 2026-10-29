-- Clickable choices (WhatsApp interactive messages: up to 3 reply buttons, or a list of up to 10 rows). Its own migration: a new
-- enum value cannot be used in the transaction that adds it.
alter type public.message_kind add value if not exists 'choices';
