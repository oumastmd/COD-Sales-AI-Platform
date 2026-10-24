-- BLANK shop for the real-conditions validation (docs/10-validation): the seller's login, her shop, her real WhatsApp number,
-- and nothing else. No product, city, courier, customer, order or cost: the seller types everything in the app.
--
-- Applied by tools/db/reset-blank.sh after `supabase db reset --no-seed`, with psql variables (no password in this file):
--   -v seller_email=... -v seller_password=...   (required)   -v seller_name=... -v shop_name=...   (optional)
-- LOCAL DATABASE ONLY. shop_settings is created with the shop by its trigger, with the default values.

\if :{?seller_email}
\else
  \echo 'seller_email is required'
  \quit
\endif
\if :{?seller_password}
\else
  \echo 'seller_password is required'
  \quit
\endif
\if :{?seller_name}
\else
  \set seller_name Vendeuse
\endif
\if :{?shop_name}
\else
  \set shop_name 'Ma boutique'
\endif

select gen_random_uuid() as seller_id, gen_random_uuid() as shop_id \gset

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at, confirmation_token, recovery_token, email_change, email_change_token_new
) values (
  '00000000-0000-0000-0000-000000000000', :'seller_id', 'authenticated', 'authenticated', :'seller_email',
  extensions.crypt(:'seller_password', extensions.gen_salt('bf')), now(), '{"provider": "email", "providers": ["email"]}',
  jsonb_build_object('display_name', :'seller_name'), now(), now(), '', '', '', ''
);

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at) values (
  gen_random_uuid(), :'seller_id', :'seller_id', 'email',
  jsonb_build_object('sub', :'seller_id', 'email', :'seller_email', 'email_verified', true, 'phone_verified', false), now(), now(), now()
);

insert into public.shops (id, name, timezone) values (:'shop_id', :'shop_name', 'Africa/Casablanca');
insert into public.profiles (user_id, display_name) values (:'seller_id', :'seller_name');
insert into public.shop_members (shop_id, user_id, role) values (:'shop_id', :'seller_id', 'owner');

-- The real test number of the Meta app « ToyFlow Test » (its identifiers are not secrets: the access token stays in the API environment).
insert into public.whatsapp_channels (shop_id, phone_number_id, waba_id, display_phone) values
  (:'shop_id', '1005362919333493', '1241690767942725', '+15551440101');
