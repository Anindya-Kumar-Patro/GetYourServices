-- pgTAP: ₹99 a month instead of commission (2026-12-23). The go-live month
-- is free; the owner sees each later month as due / paid / waived; only a
-- super admin with MFA marks months, with a reason, audited; no commission
-- is frozen on orders or recorded on completion; the agreement is accepted
-- by its terms version.
begin;
create extension if not exists pgtap with schema extensions;

select plan(19);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));

-- ------------------------------------------------------------ agreement
select results_eq($$select version, fee_paise, needed from public.my_agreement(tests.val('shop')::uuid)$$,
  $$values ('v1-fee99'::text, 9900, true)$$, 'the agreement is ₹99 a month, not yet accepted');
select throws_ok($$select public.accept_agreement(tests.val('shop')::uuid, 'v0-draft', '{}')$$, 'P0001', null,
  'old terms can''t be accepted');
SELECT public.accept_agreement(tests.val('shop')::uuid, 'v1-fee99', '{"platform": "android"}');
select results_eq($$select needed, accepted_version from public.my_agreement(tests.val('shop')::uuid)$$,
  $$values (false, 'v1-fee99'::text)$$, 'accepted');
select is((select fee_paise from public.partner_agreements where partner_id = tests.val('shop')::uuid), 9900,
  'the acceptance records the fee');
select is(public.agreement_needed(tests.val('shop')::uuid), false, 'and the shop can be sent for approval');
select tests.logout();

select tests.login_as('sita');
SELECT public.accept_invite(tests.val('c1'));
select throws_ok($$select * from public.my_shop_fees(tests.val('shop')::uuid)$$, '42501', null, 'staff don''t see the fee');
select tests.logout();

-- ------------------------------------------------------------ months
select tests.make_live(tests.val('shop')::uuid);
select tests.login_as('olga');
select is((select count(*)::int from public.my_shop_fees(tests.val('shop')::uuid)), 0, 'the go-live month is free');
select tests.logout();

-- Live since three months ago (IST): two months billable plus this one.
UPDATE public.partners set verified_at = (date_trunc('month', private.today_ist()) - interval '3 months' + interval '10 days') at time zone 'Asia/Kolkata'
  where id = tests.val('shop')::uuid;
UPDATE public.app_config set fee_upi_id = 'dwaartak@okaxis' where id = 1;
select tests.remember('this', date_trunc('month', private.today_ist())::date::text);
select tests.remember('last', (date_trunc('month', private.today_ist()) - interval '1 month')::date::text);
select tests.remember('before', (date_trunc('month', private.today_ist()) - interval '3 months')::date::text);

select tests.login_as('olga');
select results_eq($$select count(*)::int, min(status), max(amount_paise), max(upi_id) from public.my_shop_fees(tests.val('shop')::uuid)$$,
  $$values (3, 'due'::text, 9900, 'dwaartak@okaxis'::text)$$, 'three months due at ₹99, with where to pay');
select is((select max(month) from public.my_shop_fees(tests.val('shop')::uuid)), tests.val('this')::date, 'newest first is this month');
select throws_ok($$select public.admin_set_fee(tests.val('shop')::uuid, tests.val('this')::date, 'paid', 'upi', 'self')$$,
  '42501', null, 'a shop can''t mark itself paid');
select tests.logout();

-- ------------------------------------------------------------ admin
select tests.login_as('boss');
select throws_ok($$select * from public.admin_fees()$$, '42501', null, 'admins need MFA');
select tests.login_as('boss', 'aal2');
select is((select status from public.admin_fees(tests.val('last')::date) where partner_id = tests.val('shop')::uuid), 'due',
  'admin sees last month due');
select throws_ok($$select public.admin_set_fee(tests.val('shop')::uuid, tests.val('last')::date, 'paid', null, 'UPI ref 123')$$,
  '22023', null, 'paid needs how');
select throws_ok($$select public.admin_set_fee(tests.val('shop')::uuid, tests.val('before')::date, 'paid', 'upi', 'x ref')$$,
  'P0001', null, 'the go-live month is not billable');
SELECT public.admin_set_fee(tests.val('shop')::uuid, tests.val('last')::date, 'paid', 'upi', 'UPI ref 123');
select results_eq($$select status, method from public.admin_fees(tests.val('last')::date) where partner_id = tests.val('shop')::uuid$$,
  $$values ('paid'::text, 'upi'::text)$$, 'marked paid');
select is((select count(*)::int from public.audit_log where action = 'admin_set_fee' and entity_id = tests.val('shop') || ':' || tests.val('last')), 1, 'audited with the reason');
SELECT public.admin_set_fee(tests.val('shop')::uuid, tests.val('this')::date, 'waived', null, 'launch offer');
SELECT public.admin_set_fee(tests.val('shop')::uuid, tests.val('this')::date, 'due', null, 'waived by mistake');
select tests.logout();

select tests.login_as('olga');
select results_eq($$select status from public.my_shop_fees(tests.val('shop')::uuid) order by month desc$$,
  $$values ('due'::text), ('paid'::text), ('due'::text)$$, 'the owner sees paid and due months; undo works');
select tests.logout();

-- ------------------------------------------------------------ no commission
select is(private.commission_rate_on(tests.val('shop')::uuid, private.today_ist()), 0, 'no commission rate any more');
select is((select count(*)::int from pg_trigger where tgname = 'orders_accrue_commission'), 0,
  'completing an order records no commission');

select * from finish();
rollback;
