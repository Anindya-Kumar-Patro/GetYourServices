-- pgTAP: the partner agreement record (Section 4, step 6).
begin;
create extension if not exists pgtap with schema extensions;

select plan(9);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('mani', '+919822222222');   -- manager
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Agreement Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);
select tests.logout();
insert into public.partner_members (partner_id, user_id, role, status, employee_code) values
  (tests.val('shop')::uuid, tests.uid('mani'), 'manager', 'active', 'EMP-02');

select tests.login_as('olga');
select results_eq($$select version, fee_paise, needed, accepted_version from public.my_agreement(tests.val('shop')::uuid)$$,
  $$values ('v1-fee99'::text, 9900, true, null::text)$$, 'a new shop: ₹99 a month, agreement needed, nothing accepted yet');

SELECT set_config('request.headers', '{"x-forwarded-for": "203.0.113.9, 10.0.0.1", "user-agent": "x"}', true);
select lives_ok($$select public.accept_agreement(tests.val('shop')::uuid, 'v1-fee99',
  '{"platform": "android", "app_version": "0.1.0", "language": "or", "phone": "+919811111111", "notes": {"a": 1}}')$$,
  'the owner accepts version v1-fee99');
select results_eq($$select device_info from public.partner_agreements where partner_id = tests.val('shop')::uuid$$,
  $$values ('{"platform": "android", "app_version": "0.1.0", "language": "or", "ip": "203.0.113.9"}'::jsonb)$$,
  'the record keeps device facts and the caller''s IP, and drops anything else (no phone number)');
select results_eq($$select needed, accepted_version, (select fee_paise from public.partner_agreements where partner_id = tests.val('shop')::uuid)
  from public.my_agreement(tests.val('shop')::uuid)$$,
  $$values (false, 'v1-fee99'::text, 9900)$$, 'after accepting: not needed, version and fee recorded');
select results_eq($$select done from public.onboarding_checklist(tests.val('shop')::uuid) where item = 'agreement'$$,
  $$values (true)$$, 'the checklist ticks the agreement');
select throws_like($$select public.accept_agreement(tests.val('shop')::uuid, '  ')$$, '%current agreement%',
  'an empty or old version is refused');

select tests.login_as('mani');
select throws_ok($$select * from public.my_agreement(tests.val('shop')::uuid)$$, '42501', null,
  'a manager cannot see the agreement or the fee');
select throws_ok($$select public.accept_agreement(tests.val('shop')::uuid, 'v1-fee99')$$, '42501', null,
  'nor accept it');
select tests.as_anon();
select throws_ok($$select * from public.my_agreement(tests.val('shop')::uuid)$$, '42501', null, 'anon cannot call it');
select tests.logout();

select * from finish();
rollback;
