-- pgTAP: the price list as the partner app edits it (Section 4, step 5).
begin;
create extension if not exists pgtap with schema extensions;

select plan(16);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('mani', '+919822222222');   -- manager, may edit prices
select tests.create_user('mona', '+919866666666');   -- manager, may not
select tests.create_user('sita', '+919833333333');   -- staff
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));
select tests.remember('blouse', (SELECT min(id)::text from public.garment_types where category_id = tests.val('tailoring')::smallint));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Price Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);
select tests.logout();
insert into public.partner_members (partner_id, user_id, role, status, employee_code, can_edit_prices) values
  (tests.val('shop')::uuid, tests.uid('mani'), 'manager', 'active', 'EMP-02', true),
  (tests.val('shop')::uuid, tests.uid('mona'), 'manager', 'active', 'EMP-03', false),
  (tests.val('shop')::uuid, tests.uid('sita'), 'staff', 'active', 'EMP-04', false);

-- ------------------------------------------------------------ my_shops switches
select tests.login_as('mani');
select results_eq($$select role::text, can_edit_prices, can_send_quotes, can_see_customer_phone from public.my_shops()$$,
  $$values ('manager', true, false, false)$$, 'my_shops says what the owner allowed this manager');
select tests.login_as('olga');
select results_eq($$select can_edit_prices from public.my_shops()$$, $$values (false)$$,
  'the owner''s own switches stay off (the owner may do everything anyway)');

-- ------------------------------------------------------------ services
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, tests.val('blouse')::smallint, 'custom_order', 'from', 45000, 5, 4);
select results_eq($$select done from public.onboarding_checklist(tests.val('shop')::uuid) where item = 'services'$$,
  $$values (true)$$, 'one priced service ticks the price list item');
select tests.remember('svc', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

select tests.login_as('mani');
select lives_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Bridal lehenga', 'custom_order', 'quote_only', 15, 1)$$,
  'a manager allowed to edit prices adds a quote-only service with the shop''s own name');
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Free price', 'custom_order', 'quote_only', 2, 1),
         (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'No price', 'custom_order', 'fixed', 2, 1)$$,
  '23514', null, 'a fixed price needs an amount');
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, 'Wash', 'quick_job', 'per_kg', 6000, 1, 20)$$,
  '23514', null, 'a service in a category the shop does not offer is refused');
UPDATE public.services set price_paise = 50000 where id = tests.val('svc')::uuid;
select results_eq($$select price_paise, version from public.services where id = tests.val('svc')::uuid$$,
  $$values (50000::bigint, 2)$$, 'a new price is a new version (orders keep the old one)');
UPDATE public.services set active = false where id = tests.val('svc')::uuid;
select is((select active from public.services where id = tests.val('svc')::uuid), false, 'a service can be hidden');
select throws_ok($$delete from public.services where id = tests.val('svc')::uuid$$, '42501', null,
  'services are never deleted');

select tests.login_as('mona');
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Kurti', 'custom_order', 'fixed', 50000, 3, 3)$$,
  '42501', null, 'a manager without the price switch cannot add services');
UPDATE public.services set price_paise = 1 where id = tests.val('svc')::uuid;
select is((select price_paise from public.services where id = tests.val('svc')::uuid), 50000::bigint,
  'nor change a price');
select is((select count(*)::int from public.services where partner_id = tests.val('shop')::uuid), 2,
  'but can read the whole price list, hidden services included');

select tests.login_as('sita');
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Kurti', 'custom_order', 'fixed', 50000, 3, 3)$$,
  '42501', null, 'staff cannot add services');

-- ------------------------------------------------------------ one-day capacity
select tests.login_as('mona');
select lives_ok($$insert into public.capacity_overrides (partner_id, day, service_id, capacity)
  values (tests.val('shop')::uuid, current_date + 3, tests.val('svc')::uuid, 0)$$,
  'a manager sets one day''s capacity (hours editors, not price editors)');
select lives_ok($$insert into public.capacity_overrides (partner_id, day, service_id, capacity)
  values (tests.val('shop')::uuid, current_date + 3, tests.val('svc')::uuid, 8)
  on conflict (partner_id, day, service_id) do update set capacity = excluded.capacity$$,
  'setting the same day again replaces it');
select tests.login_as('sita');
select throws_ok($$insert into public.capacity_overrides (partner_id, day, service_id, capacity)
  values (tests.val('shop')::uuid, current_date + 4, tests.val('svc')::uuid, 2)$$,
  '42501', null, 'staff cannot change capacity');
select tests.logout();

select * from finish();
rollback;
