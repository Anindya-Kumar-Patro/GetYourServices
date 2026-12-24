-- pgTAP: measurement templates, garment types, services, capacity, catalogue items.
begin;
create extension if not exists pgtap with schema extensions;

select plan(33);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('mani', '+919822222222');   -- manager, no price toggle
select tests.create_user('xeno');                    -- customer
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));
select tests.remember('fabric', (SELECT id::text from public.service_categories where slug = 'fabric'));
select tests.remember('blouse', (SELECT id::text from public.garment_types where slug = 'blouse'));
select tests.remember('wash_fold', (SELECT id::text from public.garment_types where slug = 'wash_fold'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Tailors', tests.val('patia')::int, 'Plot 12, Patia',
  array[tests.val('tailoring')::smallint, tests.val('fabric')::smallint])::text);
select tests.remember('code', public.create_invite(tests.val('shop')::uuid, '+919822222222', 'manager'));
select tests.logout();
select tests.login_as('mani');
select tests.remember('joined', public.accept_invite(tests.val('code'))::text);
select tests.logout();

-- ------------------------------------------------------------ reference data
select is((select count(*)::int from public.measurement_templates), 5, 'five measurement templates are seeded');
select ok((select bool_and(private.is_i18n(f -> 'label')) from public.measurement_templates t, jsonb_array_elements(t.fields) f),
  'every measurement label is translated with English');
select is((select count(*)::int from public.garment_types g join public.service_categories c on c.id = g.category_id
           where c.vertical = 'clothing'), 25, '25 garment types are seeded (4 shoe services added 2026-12-06)');
select is((select count(*)::int from public.garment_types), 51, 'plus 26 salon menu templates (2026-12-24)');
select is((select t.slug from public.garment_types g join public.measurement_templates t on t.id = g.measurement_template_id where g.slug = 'blouse'),
  'blouse', 'a blouse uses the blouse template');
select ok(not private.is_measurement_fields('[{"key": "bust", "label": {"en": "Bust"}, "min_mm": 900, "max_mm": 500, "required": true}]'),
  'min must be below max');
select ok(not private.is_measurement_fields('[{"key": "bust", "label": {"en": "Bust"}, "min_mm": 1, "max_mm": 5, "required": true},
  {"key": "bust", "label": {"en": "Bust"}, "min_mm": 1, "max_mm": 5, "required": true}]'), 'keys are unique');
select ok(not private.is_measurement_fields('[{"key": "Bust!", "label": {"en": "Bust"}, "min_mm": 1, "max_mm": 5, "required": true}]'),
  'keys are snake_case');
select tests.as_anon();
select is((select count(*)::int from public.garment_types), 51, 'anon reads garment types');
select throws_ok($$insert into public.garment_types (category_id, slug, name) values (1, 'x', '{"en": "X"}')$$, '42501', null,
  'anon cannot add garment types');
select tests.logout();

-- ------------------------------------------------------------ services
select tests.login_as('olga');
select lives_ok($$insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, tests.val('blouse')::smallint, 'custom_order', 'from', 45000, 3, 5)$$,
  'the owner adds blouse stitching: from Rs 450, 3 days, 5 a day');
select tests.remember('svc', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));
select throws_like($$insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, tests.val('wash_fold')::smallint, 'quick_job', 'per_kg', 8000, 1, 50)$$,
  '%does not offer this category%', 'a service must be in one of the shop''s categories');
select throws_like($$insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, tests.val('blouse')::smallint, 'quick_job', 'fixed', 100, 1, 5)$$,
  '%does not use flow%', 'the flow must be one the category allows');
select throws_like($$insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, tests.val('wash_fold')::smallint, 'custom_order', 'fixed', 100, 1, 5)$$,
  '%not in this category%', 'the garment type must match the category');
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Bridal set', 'custom_order', 'quote_only', 100, 10, 1)$$,
  '23514', null, 'quote-only services carry no price');
select lives_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Bridal set', 'custom_order', 'quote_only', 10, 1)$$,
  'a shop adds a quote-only service in its own words');
select throws_ok($$insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, tests.val('blouse')::smallint, 'custom_order', 'fixed', 100, 3, 0)$$,
  '23514', null, 'capacity is at least 1 a day');
update public.services set price_paise = 50000 where id = tests.val('svc')::uuid;
select is((select version from public.services where id = tests.val('svc')::uuid), 2, 'a price change bumps the version');
update public.services set turnaround_days = 4 where id = tests.val('svc')::uuid;
select is((select version from public.services where id = tests.val('svc')::uuid), 2, 'other edits keep the version');
select throws_ok($$delete from public.services where id = tests.val('svc')::uuid$$, '42501', null, 'services are deactivated, not deleted');
select tests.logout();

select tests.login_as('mani');
select results_eq($$with u as (update public.services set price_paise = 1 where id = tests.val('svc')::uuid returning 1) select count(*)::int from u$$,
  $$values (0)$$, 'a manager without the price toggle cannot change prices');
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Saree blouse', 'custom_order', 'quote_only', 3, 2)$$,
  '42501', null, 'nor add services');
select lives_ok($$insert into public.capacity_overrides (partner_id, day, service_id, capacity) values (tests.val('shop')::uuid, current_date + 3, tests.val('svc')::uuid, 0)$$,
  'a manager closes a day for one service (hours permission)');
select lives_ok($$insert into public.capacity_overrides (partner_id, day, capacity) values (tests.val('shop')::uuid, current_date + 4, 20)$$,
  'and sets a whole-shop override');
select throws_ok($$insert into public.capacity_overrides (partner_id, day, capacity) values (tests.val('shop')::uuid, current_date + 4, 30)$$,
  '23505', null, 'one whole-shop override per day');
select tests.logout();

-- ------------------------------------------------------------ catalogue items
select tests.login_as('olga');
select lives_ok($$insert into public.catalogue_items (partner_id, category_id, name, price_paise, unit, attributes, photos)
  values (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Sambalpuri cotton, maroon', 65000, 'metre',
          '{"fabric": "cotton", "origin": "Sambalpur", "width_cm": 112}', array[tests.val('shop') || '/fabric/1.jpg'])$$,
  'the owner lists a fabric by the metre');
select throws_like($$insert into public.catalogue_items (partner_id, category_id, name, price_paise, unit)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, 'Blouse piece', 20000, 'piece')$$,
  '%does not sell stock%', 'stock only in a catalogue category');
select throws_like($$insert into public.catalogue_items (partner_id, category_id, name, price_paise, unit, photos)
  values (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Ikat silk', 250000, 'metre', array['someone-else/1.jpg'])$$,
  '%own folder%', 'photos must come from the shop''s own folder');
select throws_ok($$insert into public.catalogue_items (partner_id, category_id, name, price_paise, unit, hold_policy)
  values (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Ikat silk', 250000, 'metre', 'token_required')$$,
  '23514', null, 'a token rule needs an amount');
select tests.logout();

-- ------------------------------------------------------------ visibility
select tests.login_as('xeno');
select is((select count(*)::int from public.services where partner_id = tests.val('shop')::uuid), 0, 'a draft shop''s services are hidden');
select is((select count(*)::int from public.capacity_overrides), 0, 'customers never see capacity overrides');
select tests.logout();

select tests.make_live(tests.val('shop')::uuid);
select tests.login_as('olga');
update public.services set active = false where custom_name = 'Bridal set';
select tests.logout();

select tests.as_anon();
select results_eq($$select price_paise from public.services where partner_id = tests.val('shop')::uuid$$, $$values (50000::bigint)$$,
  'anon sees active services of a live shop at the current price');
select is((select count(*)::int from public.catalogue_items where partner_id = tests.val('shop')::uuid), 1, 'anon sees a live shop''s items');
select tests.logout();

select * from finish();
rollback;
