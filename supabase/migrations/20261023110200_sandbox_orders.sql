-- Orders taken in the sandbox. They are real rows (the agent runs the whole flow) but never take a number of the shop's
-- sequence: they get their own, high and separate, so the seller's next real order is still the next number.
alter table public.orders add column is_sandbox boolean not null default false;
comment on column public.orders.is_sandbox is 'Order taken in the sandbox: numbered apart (10 000 000 and up), left out of lists, figures and costs.';

create or replace function app.assign_order_number() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.is_sandbox then
    if new.number is null then
      select coalesce(max(o.number), 9999999) + 1 into new.number from public.orders o where o.shop_id = new.shop_id and o.is_sandbox;
    end if;
  elsif new.number is null then
    update public.shops set last_order_number = last_order_number + 1 where id = new.shop_id returning last_order_number into new.number;
  else
    update public.shops set last_order_number = new.number where id = new.shop_id and last_order_number < new.number;
  end if;
  return new;
end
$$;

-- A sandbox order is a sandbox customer's: nothing else can use the reserved numbers by mistake.
alter table public.orders add constraint orders_sandbox_number_check check (is_sandbox = (number >= 10000000));
