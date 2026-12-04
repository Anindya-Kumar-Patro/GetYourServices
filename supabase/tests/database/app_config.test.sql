-- pgTAP: supabase test db
begin;
create extension if not exists pgtap with schema extensions;

select plan(12);

-- Shape
select has_table('public', 'app_config', 'app_config exists');
select col_type_is('public', 'app_config', 'min_version', 'text', 'min_version is text');
select col_type_is('public', 'app_config', 'maintenance_mode', 'boolean', 'maintenance_mode is boolean');
select is((select count(*)::int from public.app_config), 1, 'seeded with exactly one row');

-- RLS on, and only one policy (select)
select is(
  (select relrowsecurity from pg_class where oid = 'public.app_config'::regclass),
  true,
  'row level security is enabled'
);
select policies_are('public', 'app_config', array['Anyone can read app config', 'Super admins edit app config'], 'read for all, edit for super admins');

-- anon can read
set local role anon;
select results_eq(
  'select min_version, maintenance_mode from public.app_config',
  $$values ('0.1.0'::text, false)$$,
  'anon reads the config'
);

-- anon cannot write
select throws_ok(
  $$update public.app_config set maintenance_mode = true$$,
  '42501',
  null,
  'anon cannot update'
);
select throws_ok(
  $$insert into public.app_config (id) values (1)$$,
  '42501',
  null,
  'anon cannot insert'
);
reset role;

-- authenticated can read, cannot delete
set local role authenticated;
select is((select count(*)::int from public.app_config), 1, 'authenticated reads the config');
select throws_ok($$delete from public.app_config$$, '42501', null, 'authenticated cannot delete');
reset role;

-- Constraints hold even for privileged writers
select throws_ok(
  $$update public.app_config set min_version = 'v1'$$,
  '23514',
  null,
  'min_version must look like 1.2.3'
);

select * from finish();
rollback;
