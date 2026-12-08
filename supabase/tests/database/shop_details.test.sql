-- pgTAP: shop details, weekly hours and holidays (Section 4, step 4).
begin;
create extension if not exists pgtap with schema extensions;

select plan(30);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('mani', '+919822222222');   -- manager
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('xeno', '+919855555555');   -- outsider
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('today', ((now() at time zone 'Asia/Kolkata')::date)::text);

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Details Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);
select tests.logout();
insert into public.partner_members (partner_id, user_id, role, status, employee_code) values
  (tests.val('shop')::uuid, tests.uid('mani'), 'manager', 'active', 'EMP-02'),
  (tests.val('shop')::uuid, tests.uid('sita'), 'staff', 'active', 'EMP-03');

-- ------------------------------------------------------------ details
select tests.login_as('mani');
UPDATE public.partners set description = 'Blouses and kurtis since 1998', languages = '{or,hi,en}', serves = '{women,kids}',
  home_measurement_enabled = true, home_measurement_radius_km = 5, home_measurement_fee_paise = 10000,
  pickup_enabled = true, pickup_radius_km = 3, pickup_fee_paise = 0,
  express_enabled = true, express_surcharge_pct = 50
where id = tests.val('shop')::uuid;
select results_eq($$select description, languages, serves, home_measurement_radius_km::int, home_measurement_fee_paise,
                          pickup_fee_paise, express_surcharge_pct::int
                   from public.partners where id = tests.val('shop')::uuid$$,
  $$values ('Blouses and kurtis since 1998'::text, '{or,hi,en}'::text[], '{women,kids}'::text[], 5, 10000::bigint, 0::bigint, 50)$$,
  'a manager saves about, languages, who they make for, home measurement, pickup and express');
select throws_ok($$update public.partners set home_measurement_radius_km = null where id = tests.val('shop')::uuid$$,
  '23514', null, 'home measurement switched on needs a radius');
select throws_ok($$update public.partners set express_surcharge_pct = 250 where id = tests.val('shop')::uuid$$,
  '23514', null, 'express surcharge stays within 0 to 200 %');
select throws_ok($$update public.partners set languages = '{or,xx}' where id = tests.val('shop')::uuid$$,
  '23514', null, 'an unknown language is refused');
select throws_ok($$update public.partners set serves = '{pets}' where id = tests.val('shop')::uuid$$,
  '23514', null, 'who you make for is women, men or kids');
UPDATE public.partners set home_measurement_enabled = false, home_measurement_radius_km = null where id = tests.val('shop')::uuid;
select is((select home_measurement_enabled from public.partners where id = tests.val('shop')::uuid), false,
  'home measurement can be switched off again (radius cleared)');
select throws_ok($$update public.partners set status = 'live' where id = tests.val('shop')::uuid$$,
  '42501', null, 'the shop cannot set its own status');

select tests.login_as('sita');
UPDATE public.partners set description = 'staff edit' where id = tests.val('shop')::uuid;
select isnt((select description from public.partners where id = tests.val('shop')::uuid), 'staff edit',
  'staff cannot change the shop details (RLS skips the row)');
select tests.login_as('xeno');
UPDATE public.partners set description = 'outsider edit' where id = tests.val('shop')::uuid;
select tests.login_as('olga');
select is((select description from public.partners where id = tests.val('shop')::uuid), 'Blouses and kurtis since 1998',
  'outsiders cannot change the shop details either');

-- ------------------------------------------------------------ hours
select is(public.set_shop_hours(tests.val('shop')::uuid,
  '[{"weekday":1,"opens":"10:00","closes":"13:30"},{"weekday":1,"opens":"16:00","closes":"20:30"},
    {"weekday":2,"opens":"10:00","closes":"20:30"},{"weekday":6,"opens":"09:00","closes":"14:00"}]'::jsonb), 4,
  'the owner saves a week with a lunch break on Monday');
select results_eq($$select weekday::int, opens, closes from public.partner_hours where partner_id = tests.val('shop')::uuid order by weekday, opens$$,
  $$values (1, '10:00'::time, '13:30'::time), (1, '16:00'::time, '20:30'::time), (2, '10:00'::time, '20:30'::time), (6, '09:00'::time, '14:00'::time)$$,
  'the saved week reads back as sent');
select results_eq($$select done from public.onboarding_checklist(tests.val('shop')::uuid) where item = 'hours'$$,
  $$values (true)$$, 'the checklist ticks hours');
select is(public.set_shop_hours(tests.val('shop')::uuid, '[{"weekday":3,"opens":"11:00","closes":"19:00"}]'::jsonb), 1,
  'saving again replaces the whole week');
select is((select count(*)::int from public.partner_hours where partner_id = tests.val('shop')::uuid), 1,
  'only the new week is left');
select throws_like($$select public.set_shop_hours(tests.val('shop')::uuid,
  '[{"weekday":1,"opens":"10:00","closes":"14:00"},{"weekday":1,"opens":"13:00","closes":"18:00"}]'::jsonb)$$,
  '%overlap%', 'overlapping opening times on one day are refused');
select is((select count(*)::int from public.partner_hours where partner_id = tests.val('shop')::uuid), 1,
  'a refused week leaves the old week untouched');
select throws_like($$select public.set_shop_hours(tests.val('shop')::uuid, '[{"weekday":1,"opens":"18:00","closes":"10:00"}]'::jsonb)$$,
  '%close after it opens%', 'closing before opening is refused');
select throws_like($$select public.set_shop_hours(tests.val('shop')::uuid, '[{"weekday":8,"opens":"10:00","closes":"18:00"}]'::jsonb)$$,
  '%days 1 to 7%', 'a weekday outside 1 to 7 is refused');
select throws_like($$select public.set_shop_hours(tests.val('shop')::uuid,
  '[{"weekday":1,"opens":"06:00","closes":"07:00"},{"weekday":1,"opens":"08:00","closes":"09:00"},
    {"weekday":1,"opens":"10:00","closes":"11:00"},{"weekday":1,"opens":"12:00","closes":"13:00"}]'::jsonb)$$,
  '%at most 3%', 'more than 3 opening times a day are refused');
select throws_ok($$select public.set_shop_hours(tests.val('shop')::uuid, '[{"weekday":1}]'::jsonb)$$,
  '22023', null, 'an opening time missing its times is refused');
select tests.login_as('sita');
select throws_ok($$select public.set_shop_hours(tests.val('shop')::uuid, '[]'::jsonb)$$,
  '42501', null, 'staff cannot change the hours');
select tests.as_anon();
select throws_ok($$select public.set_shop_hours(tests.val('shop')::uuid, '[]'::jsonb)$$,
  '42501', null, 'anon cannot call set_shop_hours');

-- ------------------------------------------------------------ holidays
select tests.login_as('mani');
select tests.remember('leave', public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date + 10,
  tests.val('today')::date + 12, '  Raja festival  ')::text);
select results_eq($$select to_date - from_date, note from public.partner_holidays where id = tests.val('leave')::bigint$$,
  $$values (2, 'Raja festival'::text)$$, 'a manager adds three days of leave; the note is trimmed');
select tests.remember('today_off', public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date, tests.val('today')::date)::text);
select is((select note from public.partner_holidays where id = tests.val('today_off')::bigint), null,
  'closed today, with no note');
select throws_like($$select public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date + 11, tests.val('today')::date + 15)$$,
  '%overlap%', 'leave that overlaps another is refused');
select throws_like($$select public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date - 1, tests.val('today')::date)$$,
  '%past%', 'leave cannot start in the past');
select throws_like($$select public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date + 30, tests.val('today')::date + 29)$$,
  '%end on or after%', 'leave that ends before it starts is refused');
select throws_like($$select public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date + 30, tests.val('today')::date + 120)$$,
  '%90 days%', 'leave longer than 90 days is refused');
select tests.login_as('sita');
select throws_ok($$select public.add_shop_holiday(tests.val('shop')::uuid, tests.val('today')::date + 40, tests.val('today')::date + 40)$$,
  '42501', null, 'staff cannot add leave');
select tests.login_as('olga');
DELETE from public.partner_holidays where id = tests.val('leave')::bigint;
select is((select count(*)::int from public.partner_holidays where partner_id = tests.val('shop')::uuid), 1,
  'the owner removes a holiday');
select tests.logout();

select * from finish();
rollback;
