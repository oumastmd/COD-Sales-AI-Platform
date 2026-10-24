-- Negotiation. The seller decides how far the AI may go; the server decides every price, so a concession is a percentage
-- the AI can only ask the server for, never a number it writes.
--   shop_settings.negotiation_max_percent  the most the AI may take off the goods in a conversation (0 = never)
--   shop_settings.free_delivery_from_dh    delivery is free from this basket (null = never)
--   conversations.concession_percent       what the AI already conceded to this customer (only goes up)
--   conversations.negotiation_round        how many times she pushed for a better price (the AI concedes by steps)
alter table public.shop_settings
  add column negotiation_max_percent smallint not null default 10 check (negotiation_max_percent between 0 and 30),
  add column free_delivery_from_dh numeric(10, 2) check (free_delivery_from_dh is null or free_delivery_from_dh > 0);
comment on column public.shop_settings.negotiation_max_percent is 'Highest discount (percent of the goods) the AI may grant on its own in one conversation; 0 = no negotiation.';
comment on column public.shop_settings.free_delivery_from_dh is 'Delivery is free when the basket, after discounts, reaches this amount; null = never.';

alter table public.conversations
  add column concession_percent numeric(7, 4) not null default 0 check (concession_percent between 0 and 50),
  add column negotiation_round smallint not null default 0 check (negotiation_round >= 0);
comment on column public.conversations.concession_percent is 'Discount (percent of the goods) already granted to this customer; written by the server only.';
comment on column public.conversations.negotiation_round is 'Times this customer pushed for a better price; the AI concedes in steps.';
