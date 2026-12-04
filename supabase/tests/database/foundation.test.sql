-- pgTAP: foundation migration (places, profiles, admins, consents, audit, config).
begin;
create extension if not exists pgtap with schema extensions;

select plan(56);

-- ------------------------------------------------------------ global rules
select is(
  (select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  0, 'every table in public has row level security on');
select ok(not has_schema_privilege('anon', 'private', 'usage'), 'anon cannot use the private schema');
select ok(not has_schema_privilege('authenticated', 'private', 'usage'), 'authenticated cannot use the private schema');
select ok(not has_function_privilege('authenticated', 'private.audit(text,text,text,jsonb,jsonb,text)', 'execute'),
  'apps cannot write the audit log directly');
select ok(not has_function_privilege('authenticated', 'private.handle_new_user()', 'execute'),
  'apps cannot call the new-user trigger function');

-- ------------------------------------------------------------ i18n names
select ok(private.is_i18n('{"en": "Patia", "or": "ପଟିଆ"}'), 'en + or is a valid name');
select ok(private.is_i18n('{"en": "Patia", "kn": "ಪಟಿಯಾ"}'), 'a new language needs no schema change');
select ok(not private.is_i18n('{"or": "ପଟିଆ"}'), 'English is required');
select ok(not private.is_i18n('{"en": "  "}'), 'blank English is rejected');
select ok(not private.is_i18n('{"en": "Patia", "or": ""}'), 'blank translation is rejected');
select ok(not private.is_i18n('{"en": "Patia", "Odia": "x"}'), 'keys must be language codes');
select ok(not private.is_i18n('{"en": 5}'), 'values must be strings');
select ok(not private.is_i18n('"Patia"'), 'must be an object');
select throws_ok($$insert into public.areas (city_id, slug, name)
  select id, 'bad', '{"or": "x"}' from public.cities where code = 'BBS'$$,
  '23514', null, 'areas enforce translated names');

-- ------------------------------------------------------------ seed
select results_eq($$select code from public.languages order by sort$$, $$values ('en'), ('or'), ('hi')$$,
  'English, Odia and Hindi are seeded');
select is((select default_language from public.states where code = 'OD'), 'or', 'Odisha defaults to Odia');
select is((select code from public.cities where slug = 'bhubaneswar'), 'BBS', 'Bhubaneswar uses order prefix BBS');
select is((select count(*)::int from public.areas a join public.cities c on c.id = a.city_id where c.code = 'BBS'),
  42, '42 Bhubaneswar areas are seeded');
select throws_ok($$insert into public.cities (state_id, slug, code, name)
  select id, 'cuttack', 'BBS', '{"en": "Cuttack"}' from public.states where code = 'OD'$$,
  '23505', null, 'order prefixes are unique');

-- ------------------------------------------------------------ fixtures
select tests.create_user('asha');
select tests.create_user('ravi', '+919800000001');
select tests.create_user('boss');
select tests.create_user('helper');
select tests.make_admin('boss', 'super_admin');
select tests.make_admin('helper', 'support');

-- ------------------------------------------------------------ profiles
select is((select count(*)::int from public.profiles where id in (tests.uid('asha'), tests.uid('ravi'))),
  2, 'a profile is created for every new user');
select is((select phone from public.profiles where id = tests.uid('ravi')), '+919800000001',
  'a confirmed phone is mirrored in E.164');
select is((select phone from public.profiles where id = tests.uid('asha')), null, 'no phone until verified');

UPDATE auth.users set phone = '919800000002', phone_confirmed_at = now() where id = tests.uid('asha');
select is((select phone from public.profiles where id = tests.uid('asha')), '+919800000002',
  'verifying a phone later updates the profile');
UPDATE auth.users set phone = '919800000003', phone_confirmed_at = null where id = tests.uid('asha');
select is((select phone from public.profiles where id = tests.uid('asha')), null,
  'an unconfirmed phone change clears the mirrored number');

select tests.login_as('asha');
select results_eq($$select id from public.profiles$$, array[tests.uid('asha')], 'a user sees only their own profile');
select lives_ok($$update public.profiles set display_name = 'Asha', language = 'or' where id = tests.uid('asha')$$,
  'a user edits their name and language');
select throws_ok($$update public.profiles set phone = '+919999999999' where id = tests.uid('asha')$$,
  '42501', null, 'a user cannot write their phone directly');
select results_eq($$with u as (update public.profiles set display_name = 'x' where id = tests.uid('ravi') returning 1)
  select count(*)::int from u$$, $$values (0)$$, 'a user cannot edit someone else''s profile');
select throws_ok($$delete from public.profiles where id = tests.uid('asha')$$, '42501', null, 'profiles cannot be deleted by apps');
select throws_ok($$insert into public.platform_admins (user_id, role) values (tests.uid('asha'), 'super_admin')$$,
  '42501', null, 'nobody can make themselves admin');
select is((select count(*)::int from public.platform_admins), 0, 'a non-admin sees no admin rows');
select is((select count(*)::int from public.audit_log), 0, 'a non-admin cannot read the audit log');
select tests.logout();
select is((select display_name from public.profiles where id = tests.uid('asha')), 'Asha', 'the own edit was saved');

select tests.as_anon();
select throws_ok($$select * from public.profiles$$, '42501', null, 'anon cannot read profiles');
select is((select count(*)::int from public.areas), 42, 'anon can read areas (pickers work before sign-in)');
select throws_ok($$insert into public.areas (city_id, slug, name) values (1, 'x', '{"en":"X"}')$$,
  '42501', null, 'anon cannot add areas');
select tests.logout();

-- ------------------------------------------------------------ admins and MFA
select tests.claims_for('boss');
select ok(not private.is_admin(), 'an admin without MFA is not treated as admin');
select is(private.is_super_admin(), false, 'without MFA is_super_admin is false, never null');
select tests.claims_for('boss', 'aal2');
select ok(private.is_super_admin(), 'a super admin with MFA is admin');
select tests.claims_for('helper', 'aal2');
select ok(private.is_admin() and not private.is_super_admin(), 'support is admin but not super admin');
select tests.logout();
select tests.login_as('boss');
select is((select count(*)::int from public.platform_admins), 1, 'an admin sees their own admin row before MFA');
select results_eq($$with u as (update public.areas set sort = 99 where slug = 'patia' returning 1) select count(*)::int from u$$,
  $$values (0)$$, 'an admin without MFA cannot edit areas');
select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.profiles where id in (tests.uid('asha'), tests.uid('ravi'))), 2,
  'an admin with MFA reads profiles');
select lives_ok($$update public.areas set name = name || '{"or": "ପଟିଆ"}' where slug = 'patia'$$,
  'a super admin with MFA edits area names');
select lives_ok($$update public.app_config set request_reply_minutes = 90$$, 'a super admin edits timers');
select throws_ok($$update public.app_config set over_estimate_pct = 150$$, '23514', null, 'timer settings are range-checked');
select throws_ok($$delete from public.areas where slug = 'patia'$$, '42501', null, 'areas are deactivated, never deleted');
select tests.logout();
select is((select request_reply_minutes from public.app_config), 90::smallint, 'the timer change was saved');

select tests.login_as('helper', 'aal2');
select results_eq($$with u as (update public.app_config set request_reply_minutes = 5 returning 1) select count(*)::int from u$$,
  $$values (0)$$, 'support cannot change settings');
select tests.logout();

select tests.login_as('ravi');
select results_eq($$with u as (update public.app_config set maintenance_mode = true returning 1) select count(*)::int from u$$,
  $$values (0)$$, 'a normal user cannot change settings');
select tests.logout();

-- ------------------------------------------------------------ consents
select tests.login_as('asha');
select lives_ok($$insert into public.consents (user_id, purpose, granted, policy_version, source)
  values (tests.uid('asha'), 'whatsapp_updates', true, '2026-12', 'customer_app')$$, 'a user records a consent');
select lives_ok($$insert into public.consents (user_id, purpose, granted, policy_version, source)
  values (tests.uid('asha'), 'whatsapp_updates', false, '2026-12', 'customer_app')$$, 'a user withdraws it');
select throws_ok($$insert into public.consents (user_id, purpose, granted, policy_version, source)
  values (tests.uid('ravi'), 'marketing', true, '2026-12', 'customer_app')$$, '42501', null,
  'a user cannot record consent for someone else');
select throws_ok($$update public.consents set granted = true$$, '42501', null, 'consents are append-only');
select results_eq($$select granted from public.consents where purpose = 'whatsapp_updates' order by created_at desc, id desc limit 1$$,
  $$values (false)$$, 'the latest row is the current choice');
select tests.logout();

select tests.login_as('ravi');
select is((select count(*)::int from public.consents), 0, 'a user cannot see others'' consents');
select tests.logout();

select * from finish();
rollback;
