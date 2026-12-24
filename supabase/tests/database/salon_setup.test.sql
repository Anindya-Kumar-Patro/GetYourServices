-- pgTAP: Section 6 step 2 — salon setup. A shop registers as a hair salon
-- or beauty parlour (vertical beauty) and says who it serves; it only
-- offers categories of its own vertical; the owner may switch between the
-- two salon kinds but a tailor can't become a salon; salon menu templates;
-- my_shops and admin_shops carry the kind.
begin;
create extension if not exists pgtap with schema extensions;

select plan(22);

select tests.create_user('olga', '+919811111111');   -- salon owner
select tests.create_user('tara', '+919822222222');   -- tailor
select tests.create_user('sita', '+919833333333');   -- salon staff
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('hair', (SELECT id::text from public.service_categories where slug = 'hair'));
select tests.remember('nails', (SELECT id::text from public.service_categories where slug = 'nails'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));

-- ------------------------------------------------------------ registering
select tests.login_as('olga');
select throws_ok($$select public.create_shop('Glow Salon', tests.val('patia')::int, 'Plot 4, Patia',
  array[tests.val('hair')::smallint, tests.val('tailoring')::smallint], p_shop_kind => 'hair_salon', p_serves => array['women'])$$,
  'P0001', 'these services do not fit this kind of shop', 'a salon cannot offer tailoring');
select throws_ok($$select public.create_shop('Glow Salon', tests.val('patia')::int, 'Plot 4, Patia',
  array[tests.val('hair')::smallint], p_shop_kind => 'hair_salon')$$,
  'P0001', 'choose who you serve', 'a salon says who it serves');
select throws_ok($$select public.create_shop('Glow Salon', tests.val('patia')::int, 'Plot 4, Patia',
  array[tests.val('hair')::smallint], p_shop_kind => 'spa_resort', p_serves => array['women'])$$,
  'P0001', 'unknown kind of shop', 'only hair salons and beauty parlours');
select tests.remember('salon', public.create_shop('Glow Salon', tests.val('patia')::int, 'Plot 4, Patia',
  array[tests.val('hair')::smallint], p_shop_kind => 'hair_salon', p_serves => array['women', 'men', 'women'])::text);
select is((SELECT array[vertical, shop_kind] from public.partners where id = tests.val('salon')::uuid),
  array['beauty', 'hair_salon'], 'the salon is a beauty shop of kind hair salon');
select is((SELECT serves from public.partners where id = tests.val('salon')::uuid), array['men', 'women'],
  'women and men = unisex (stored once each, sorted)');
select is((SELECT array[seats, slot_step_min]::int[] from public.partners where id = tests.val('salon')::uuid),
  array[1, 30], 'a new salon starts with one seat and 30-minute slots');
select is((SELECT array[vertical, shop_kind] from public.my_shops() where partner_id = tests.val('salon')::uuid),
  array['beauty', 'hair_salon'], 'my_shops tells the app it is a salon');

select tests.login_as('tara');
select throws_ok($$select public.create_shop('Tara Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('hair')::smallint])$$,
  'P0001', 'these services do not fit this kind of shop', 'a tailor cannot offer haircuts');
select tests.remember('tailor', public.create_shop('Tara Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);
select is((SELECT vertical || '/' || coalesce(shop_kind, '-') from public.partners where id = tests.val('tailor')::uuid),
  'clothing/-', 'a shop without a kind is still a tailor (hidden for now, code kept)');
select throws_ok($$update public.partners set shop_kind = 'hair_salon' where id = tests.val('tailor')::uuid$$,
  '23514', null, 'a tailor cannot turn into a salon');

-- ------------------------------------------------------------ categories later
select tests.login_as('olga');
select throws_ok($$insert into public.partner_categories (partner_id, category_id)
  values (tests.val('salon')::uuid, tests.val('tailoring')::smallint)$$,
  'P0001', 'this category does not fit this kind of shop', 'a salon cannot add a tailoring category later');
select lives_ok($$insert into public.partner_categories (partner_id, category_id)
  values (tests.val('salon')::uuid, tests.val('nails')::smallint)$$, 'a salon adds nails');

-- ------------------------------------------------------------ switching kind
select lives_ok($$update public.partners set shop_kind = 'beauty_parlour' where id = tests.val('salon')::uuid$$,
  'the owner switches hair salon -> beauty parlour');
select is((SELECT shop_kind from public.partners where id = tests.val('salon')::uuid), 'beauty_parlour', 'switched');
select throws_ok($$update public.partners set shop_kind = null where id = tests.val('salon')::uuid$$,
  '23514', null, 'a salon cannot drop its kind');
select throws_ok($$update public.partners set vertical = 'clothing' where id = tests.val('salon')::uuid$$,
  '42501', null, 'the shop cannot change its vertical');

select tests.remember('c1', public.create_invite(tests.val('salon')::uuid, '+919833333333', 'staff'));
select tests.login_as('sita');
SELECT public.accept_invite(tests.val('c1'));
UPDATE public.partners set shop_kind = 'hair_salon' where id = tests.val('salon')::uuid;
select is((SELECT shop_kind from public.partners where id = tests.val('salon')::uuid), 'beauty_parlour',
  'staff cannot change the kind of shop');

-- ------------------------------------------------------------ menu templates
select is((SELECT count(*)::int from public.garment_types g join public.service_categories c on c.id = g.category_id
           where c.vertical = 'beauty' and g.default_duration_min is not null and g.default_audience is not null), 26,
  'every beauty category has menu templates with a length and an audience');
select is((SELECT count(distinct g.category_id)::int from public.garment_types g join public.service_categories c on c.id = g.category_id
           where c.vertical = 'beauty'), 6, 'all six beauty categories have templates');

select tests.login_as('olga');
select lives_ok($$insert into public.services (partner_id, category_id, garment_type_id, custom_name, flow_type,
    pricing_mode, price_paise, duration_min, audience)
  values (tests.val('salon')::uuid, tests.val('hair')::smallint,
    (select id from public.garment_types where slug = 'female_haircut'), 'Female haircut', 'appointment', 'fixed', 50000, 45, 'women')$$,
  'a service made from a template keeps the template link');

-- ------------------------------------------------------------ admin
select tests.login_as('boss', 'aal2');
select is((SELECT shop_kind from public.admin_shops(null, 'Glow Salon')), 'beauty_parlour', 'admin sees the kind of shop');
select is((SELECT vertical from public.admin_shops(null, 'Tara Tailors')), 'clothing', 'and the vertical');

select * from finish();
rollback;
