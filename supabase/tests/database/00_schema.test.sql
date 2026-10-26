-- Structure and security of the schema: nothing is reachable by accident.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

select is(
  (select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind = 'r'),
  34,
  'the public schema has 34 tables'
);

select is(
  (select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  0,
  'row level security is on for every table of public'
);

select is(
  (select count(*)::int from information_schema.role_table_grants where table_schema = 'public' and grantee = 'anon'),
  0,
  'anon has no privilege on any table of public'
);

select is(
  (select count(*)::int from information_schema.role_table_grants where table_schema = 'public' and grantee = 'authenticated' and privilege_type in ('TRUNCATE', 'REFERENCES', 'TRIGGER')),
  0,
  'authenticated never truncates, references or triggers'
);

select is(
  (select count(*)::int from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')),
  0,
  'anon can call no function of public (the RPC surface is closed)'
);

select is(
  (select array_agg(p.proname::text order by p.proname) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and has_function_privilege('authenticated', p.oid, 'execute')),
  array['adjust_stock'],
  'the only function of public the app can call is adjust_stock'
);

select is(
  (select count(*)::int from pg_namespace where nspname = 'app' and has_schema_privilege('anon', oid, 'usage')),
  0,
  'anon cannot even enter the private schema app'
);

select is(
  (select count(*)::int from pg_constraint c join pg_namespace n on n.oid = c.connamespace
   where n.nspname = 'public' and c.contype = 'f' and array_length(c.conkey, 1) >= 2 and c.confrelid <> 'public.shops'::regclass
     and exists (select 1 from pg_attribute a where a.attrelid = c.conrelid and a.attnum = any (c.conkey) and a.attname = 'shop_id')),
  (select count(*)::int from pg_constraint c join pg_namespace n on n.oid = c.connamespace
   where n.nspname = 'public' and c.contype = 'f' and c.confrelid <> 'public.shops'::regclass and c.confrelid <> 'auth.users'::regclass),
  'every foreign key between business tables is composite (parent id, shop id)'
);

select is(
  (select count(*)::int from pg_attribute a join pg_class c on c.oid = a.attrelid join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and a.attname = 'shop_id' and not a.attnotnull and c.relname <> 'whatsapp_webhook_events'),
  0,
  'every shop_id is NOT NULL (a raw webhook of an unknown number has no shop yet)'
);

select is(
  (select count(*)::int from pg_tables t where t.schemaname = 'public' and t.tablename <> 'shops'
   and not exists (select 1 from pg_attribute a where a.attrelid = ('public.' || t.tablename)::regclass and a.attname = 'shop_id')),
  1,
  'only profiles goes without shop_id (shops carries it as its own id)'
);

select is(
  (select count(*)::int from pg_tables t where t.schemaname = 'public'
   and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t.tablename and p.cmd in ('SELECT', 'ALL'))),
  4,
  'every table has a read policy, except the four backend-only ones'
);

select is(
  (select array_agg(tablename::text order by tablename) from pg_tables t where t.schemaname = 'public'
   and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t.tablename and p.cmd in ('SELECT', 'ALL'))),
  array['domain_events', 'knowledge_embeddings', 'whatsapp_channels', 'whatsapp_webhook_events'],
  'the tables without a policy are the backend-only ones'
);

select is(
  (select count(*)::int from storage.buckets where id in ('product-media', 'chat-media') and not public),
  2,
  'both buckets exist and are private'
);

select is(
  (select count(*)::int from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public'),
  23,
  'twenty-three tables are published to the live screens'
);

-- A table the app listens to and that is not published breaks the whole realtime subscription: the order lines and the
-- pack lines are watched with their order and their pack.
select is(
  (select count(*)::int from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename in ('order_items', 'pack_items')),
  2,
  'the lines of orders and of packs are published'
);

select has_extension('vector', 'pgvector is installed');

select is(
  (select count(*)::int from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname in ('public', 'app') and p.prosecdef and (p.proconfig is null or not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'))),
  0,
  'every SECURITY DEFINER function pins its search_path'
);

select * from finish();
rollback;
