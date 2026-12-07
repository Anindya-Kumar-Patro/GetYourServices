-- pgTAP: shop page (shop_profile) and shop reports.
begin;
create extension if not exists pgtap with schema extensions;

select plan(22);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- customer
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
UPDATE public.profiles set display_name = 'Asha Mohanty' where id = tests.uid('asha');
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Olga Wash', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('draft', public.create_shop('Zz Olga Draft', tests.val('patia')::int, 'Plot 13, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 2, 50);
INSERT into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity, active)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, 'Old service', 'quick_job', 'fixed', 100, 1, 5, false);
select tests.logout();
-- Open every day; on leave in 10 days.
INSERT into public.partner_hours (partner_id, weekday, opens, closes)
  select tests.val('shop')::uuid, d, '09:00', '20:00' from generate_series(1, 7) d;
INSERT into public.partner_holidays (partner_id, from_date, to_date, note)
  values (tests.val('shop')::uuid, (now() at time zone 'Asia/Kolkata')::date + 10, (now() at time zone 'Asia/Kolkata')::date + 12, 'Raja'),
         (tests.val('shop')::uuid, (now() at time zone 'Asia/Kolkata')::date - 30, (now() at time zone 'Asia/Kolkata')::date - 28, 'Past');
UPDATE public.partners set phone_public = '+919437000000', pickup_enabled = true, pickup_radius_km = 3, pickup_fee_paise = 3000
  where id = tests.val('shop')::uuid;
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid and active));

-- Two completed orders: one reviewed and answered, one review hidden by an admin.
select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.logout();
UPDATE public.orders set status = 'completed', completed_at = now() where id in (tests.val('o1')::uuid, tests.val('o2')::uuid);
select tests.login_as('asha');
select tests.remember('r1', public.submit_review(tests.val('o1')::uuid, 5::smallint, 'Crisp and on time')::text);
select tests.remember('r2', public.submit_review(tests.val('o2')::uuid, 1::smallint, 'Spam spam')::text);
select tests.logout();
UPDATE public.reviews set partner_reply = 'Thank you!', reply_at = now() where id = tests.val('r1')::uuid;
UPDATE public.reviews set status = 'hidden' where id = tests.val('r2')::uuid;

-- ------------------------------------------------------------ shop_profile
select tests.as_anon();
create temp table sp as select public.shop_profile(tests.val('shop')::uuid) j;
grant select on sp to public;
select is((select j ->> 'shop_name' from sp), 'Zz Olga Wash', 'anon reads a live shop page');
select is(public.shop_profile(tests.val('draft')::uuid), null, 'a draft shop has no page');
select is((select j ->> 'phone' from sp), '+919437000000', 'the shop''s own number is public');
select is((select (j ->> 'pickup_fee_paise')::int from sp), 3000, 'pickup fee in paise');
select is((select j -> 'city_name' ->> 'en' from sp), 'Bhubaneswar', 'city name');
select is((select jsonb_array_length(j -> 'hours') from sp), 7, 'opening hours');
select is((select jsonb_array_length(j -> 'holidays') from sp), 1, 'only upcoming holidays');
select is((select j -> 'holidays' -> 0 ->> 'note' from sp), 'Raja', 'holiday note');
select is((select jsonb_array_length(j -> 'services') from sp), 1, 'inactive services are left out');
select is((select j -> 'services' -> 0 -> 'name' ->> 'en' from sp), 'Wash and fold', 'garment name when the shop has no wording of its own');
select is((select (j -> 'services' -> 0 ->> 'earliest_ready')::date from sp),
  public.earliest_ready_date(tests.val('wash')::uuid), 'earliest ready date per service');
select ok((select (j -> 'services' -> 0 ->> 'earliest_ready')::date from sp) >= (now() at time zone 'Asia/Kolkata')::date + 2,
  'ready date respects turnaround');
select is((select j -> 'rating_bars' from sp), '[1, 0, 0, 0, 0]'::jsonb, 'star bars count visible reviews only');
select is((select jsonb_array_length(j -> 'reviews') from sp), 1, 'hidden reviews never show');
select is((select j -> 'reviews' -> 0 ->> 'partner_reply' from sp), 'Thank you!', 'the shop''s reply comes with the review');
select is((select j -> 'reviews' -> 0 ->> 'reviewer_name' from sp), 'Asha', 'first name only');
select tests.logout();

-- ------------------------------------------------------------ reports
select tests.login_as('bina');
select lives_ok($$insert into public.shop_reports (partner_id, reason) values (tests.val('shop')::uuid, 'wrong_details')$$,
  'a customer reports a shop');
select throws_ok($$insert into public.shop_reports (partner_id, reason) values (tests.val('shop')::uuid, 'closed_or_moved')$$,
  '23505', null, 'one open report per customer per shop');
select throws_ok($$insert into public.shop_reports (partner_id, reason) values (tests.val('shop')::uuid, 'other')$$,
  '23514', null, '"other" needs a note');
select throws_ok($$insert into public.shop_reports (partner_id, reason, note) values (tests.val('draft')::uuid, 'other', 'x')$$,
  '42501', null, 'only live shops can be reported');
select tests.logout();

select tests.login_as('olga');
select is((select count(*)::int from public.shop_reports), 0, 'the shop never sees reports about it');
select tests.logout();

select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.shop_reports where partner_id = tests.val('shop')::uuid), 1, 'admins see the queue');
select tests.logout();

select * from finish();
rollback;
