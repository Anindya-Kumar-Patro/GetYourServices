-- pgTAP: discovery (area centres, distance_m, discover_shops).
-- Dev also holds sample shops, so every check is scoped to this file's shops.
begin;
create extension if not exists pgtap with schema extensions;

select plan(16);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');
select tests.create_user('tara', '+919822222222');
select tests.create_user('dina', '+919833333333');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('naya', (SELECT id::text from public.areas where slug = 'nayapalli'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));

select tests.login_as('olga');
select tests.remember('a', public.create_shop('Zz Olga Wash House', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.logout();
select tests.login_as('tara');
select tests.remember('b', public.create_shop('Zz Tara Stitch Studio', tests.val('naya')::int, 'Plot 3, Nayapalli', array[tests.val('tailoring')::smallint])::text);
select tests.logout();
select tests.login_as('dina');
select tests.remember('c', public.create_shop('Zz Dina Draft Tailors', tests.val('patia')::int, 'Plot 9, Patia', array[tests.val('tailoring')::smallint])::text);
select tests.logout();

INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('a')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 50),
         (tests.val('b')::uuid, tests.val('tailoring')::smallint, (SELECT id from public.garment_types where slug = 'blouse'), 'custom_order', 'from', 45000, 4, 5);
-- Shop A is open all day, every day; shop B has no hours (closed).
INSERT into public.partner_hours (partner_id, weekday, opens, closes)
  select tests.val('a')::uuid, d, '00:00', '23:59:59' from generate_series(1, 7) d;
UPDATE public.partners set reply_rate_pct = 90, rating_avg = 4.6 where id = tests.val('a')::uuid;
select tests.make_live(tests.val('a')::uuid);
select tests.make_live(tests.val('b')::uuid);
-- Shop C stays a draft.

create temp table mine as select tests.val('a')::uuid a, tests.val('b')::uuid b, tests.val('c')::uuid c;
grant select on mine to public;

-- ------------------------------------------------------------ area centres and distance
select is((select count(*)::int from public.areas where lat is null), 0, 'every area has a centre point');
select ok(
  (select public.distance_m(a.lat, a.lng, b.lat, b.lng) from public.areas a, public.areas b
   where a.slug = 'patia' and b.slug = 'nayapalli') between 5000 and 9000,
  'Patia to Nayapalli is several kilometres'
);

-- ------------------------------------------------------------ visibility
select tests.as_anon();
select is(
  (select count(*)::int from public.discover_shops(tests.val('patia')::int) d, mine m where d.id in (m.a, m.b)),
  2, 'anon sees both live shops'
);
select is(
  (select count(*)::int from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.c),
  0, 'a draft shop never appears'
);
select tests.logout();

select tests.login_as('dina');
select is(
  (select count(*)::int from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.c),
  0, 'not even to its own owner (customer list shows live shops only)'
);
select tests.logout();

-- ------------------------------------------------------------ what each row says
select tests.as_anon();
select is(
  (select d.distance_m from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.a),
  0, 'a shop without its own coordinates sits at its area centre'
);
select ok(
  (select d.distance_m from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.b) > 5000,
  'the Nayapalli shop is measured from Patia'
);
select is(
  (select d.from_price_paise from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.a),
  8000::bigint, 'from-price is the cheapest active priced service'
);
select is(
  (select d.open_now from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.a),
  true, 'open now within its hours'
);
select is(
  (select d.open_now from public.discover_shops(tests.val('patia')::int) d, mine m where d.id = m.b),
  false, 'closed with no hours'
);

-- ------------------------------------------------------------ filters, search, order
select is(
  (select array_agg(d.id) from public.discover_shops(tests.val('patia')::int, tests.val('tailoring')::smallint) d, mine m
   where d.id in (m.a, m.b)),
  (select array[m.b] from mine m), 'category filter keeps only shops offering it'
);
select is(
  (select array_agg(d.id) from public.discover_shops(tests.val('patia')::int, null, 'wash and') d, mine m
   where d.id in (m.a, m.b)),
  (select array[m.a] from mine m), 'search finds a garment/service name'
);
select is(
  (select array_agg(d.id) from public.discover_shops(tests.val('patia')::int, null, 'ବ୍ଲାଉଜ୍') d, mine m
   where d.id in (m.a, m.b)),
  (select array[m.b] from mine m), 'search works in Odia'
);
select is(
  (select count(*)::int from public.discover_shops(tests.val('patia')::int, null, '%') d, mine m where d.id in (m.a, m.b)),
  0, 'a % in the query is literal, not a wildcard'
);
select ok(
  (select min(d.ord) filter (where d.id = m.a) < min(d.ord) filter (where d.id = m.b)
   from (select x.id, row_number() over () as ord from public.discover_shops(tests.val('patia')::int, null, null, 100) x) d, mine m),
  'open, nearby, responsive shop ranks first'
);
select is(
  (select count(*)::int from public.discover_shops(tests.val('patia')::int, null, null, 100000)),
  (select least(count(*), 100)::int from public.partners p
   where p.status = 'live' and p.city_id = (select city_id from public.areas where slug = 'patia')),
  'the limit is capped at 100'
);
select tests.logout();

select * from finish();
rollback;
