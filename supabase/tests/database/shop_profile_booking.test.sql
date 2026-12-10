-- pgTAP: Section 5 step 2 — the shop page carries the app-booking discount
-- and each service's flow, for anyone (signed in or not), live shops only.
begin;
create extension if not exists pgtap with schema extensions;

select plan(6);

select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
select tests.logout();

select tests.as_anon();
select is(public.shop_profile(tests.val('shop')::uuid), null, 'a shop that is not live has no page');
select tests.logout();

select tests.make_live(tests.val('shop')::uuid);
select tests.login_as('olga');
SELECT public.set_app_discount(tests.val('shop')::uuid, 12);
select tests.logout();

select tests.as_anon();
select is((public.shop_profile(tests.val('shop')::uuid) ->> 'app_discount_pct')::int, 12, 'visitors see the app discount');
select is(public.shop_profile(tests.val('shop')::uuid) #>> '{services,0,flow_type}', 'quick_job', 'each service says how it is booked');
select tests.logout();

select tests.login_as('asha');
select is((public.shop_profile(tests.val('shop')::uuid) ->> 'app_discount_pct')::int, 12, 'customers see the app discount');
select ok(public.shop_profile(tests.val('shop')::uuid) #> '{services,0}' ? 'earliest_ready', 'services still carry the earliest ready date');
select tests.logout();

select tests.login_as('olga');
SELECT public.set_app_discount(tests.val('shop')::uuid, 0);
select tests.logout();
select tests.as_anon();
select is((public.shop_profile(tests.val('shop')::uuid) ->> 'app_discount_pct')::int, 0, 'no discount reads as 0');
select tests.logout();

select * from finish();
rollback;
