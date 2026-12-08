-- pgTAP: shop onboarding (partner_photos, my_shops, onboarding_checklist, submit_shop).
begin;
create extension if not exists pgtap with schema extensions;

select plan(37);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('mani', '+919822222222');   -- manager
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('pia', '+919844444444');    -- paused staff
select tests.create_user('xeno', '+919855555555');   -- outsider
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('naya', (SELECT id::text from public.areas where slug = 'nayapalli'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('blouse', (SELECT min(id)::text from public.garment_types where category_id = tests.val('tailoring')::smallint));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Onboard Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);
select tests.logout();
insert into public.partner_members (partner_id, user_id, role, status, employee_code) values
  (tests.val('shop')::uuid, tests.uid('mani'), 'manager', 'active', 'EMP-02'),
  (tests.val('shop')::uuid, tests.uid('sita'), 'staff', 'active', 'EMP-03'),
  (tests.val('shop')::uuid, tests.uid('pia'), 'staff', 'paused', 'EMP-04');

select has_table('public', 'partner_photos', 'partner_photos exists');
select ok((select relrowsecurity from pg_class where oid = 'public.partner_photos'::regclass), 'partner_photos has RLS on');

-- ------------------------------------------------------------ my shops
select tests.login_as('olga');
select results_eq($$select shop_name, status::text, role::text, employee_code from public.my_shops()$$,
  $$values ('Zz Onboard Tailors', 'draft', 'owner', 'EMP-01')$$, 'the owner sees the draft shop as owner, EMP-01');
select tests.login_as('sita');
select results_eq($$select role::text, employee_code from public.my_shops()$$, $$values ('staff', 'EMP-03')$$,
  'staff see the shop with their role and EMP ID');
select tests.login_as('pia');
select is((select count(*)::int from public.my_shops()), 0, 'a paused employee has no shop to open');
select tests.login_as('xeno');
select is((select count(*)::int from public.my_shops()), 0, 'someone with no shop gets an empty list (register or join)');
select tests.as_anon();
select throws_ok($$select * from public.my_shops()$$, '42501', null, 'anon cannot list shops');
select tests.logout();

-- ------------------------------------------------------------ checklist
select tests.login_as('olga');
select results_eq($$select item, done, required from public.onboarding_checklist(tests.val('shop')::uuid)$$,
  $$values ('location', false, false), ('hours', false, true), ('services', false, true), ('front_photo', false, true),
           ('inside_photo', false, true), ('work_photos', false, true), ('id_proof', false, true),
           ('shop_proof', false, true), ('agreement', false, true)$$,
  'a new shop has nine checklist items, all to do; location does not block');
select tests.login_as('sita');
select is((select count(*)::int from public.onboarding_checklist(tests.val('shop')::uuid)), 9, 'staff can read the checklist');
select tests.login_as('xeno');
select throws_ok($$select * from public.onboarding_checklist(tests.val('shop')::uuid)$$, '42501', null,
  'outsiders cannot read a shop''s checklist');
select tests.logout();

-- ------------------------------------------------------------ photos
select tests.login_as('olga');
select lives_ok($$insert into public.partner_photos (partner_id, kind, storage_path)
  values (tests.val('shop')::uuid, 'front', tests.val('shop') || '/front-1.jpg')$$, 'the owner adds the front photo');
select throws_ok($$insert into public.partner_photos (partner_id, kind, storage_path)
  values (tests.val('shop')::uuid, 'front', tests.val('shop') || '/front-2.jpg')$$, '23505', null, 'only one front photo');
select throws_ok($$insert into public.partner_photos (partner_id, kind, storage_path)
  values (tests.val('shop')::uuid, 'work', '00000000-0000-0000-0000-000000000000/w.jpg')$$, '23514', null,
  'a photo must be in the shop''s own folder');
select throws_ok(format($$insert into public.partner_photos (partner_id, kind, storage_path, garment_type_id)
  values (%L, 'inside', %L, %s)$$, tests.val('shop'), tests.val('shop') || '/in.jpg', tests.val('blouse')), '23514', null,
  'only work photos carry a garment');
select tests.login_as('mani');
select lives_ok(format($$insert into public.partner_photos (partner_id, kind, storage_path, garment_type_id, caption)
  values (%L, 'work', %L, %s, 'Boat-neck blouse')$$, tests.val('shop'), tests.val('shop') || '/w1.jpg', tests.val('blouse')),
  'a manager adds a work photo with a garment and caption');
select lives_ok($$update public.partner_photos set sort = 3 where storage_path = tests.val('shop') || '/w1.jpg'$$,
  'a manager reorders photos');
select throws_ok($$update public.partner_photos set storage_path = 'x' where storage_path = tests.val('shop') || '/w1.jpg'$$,
  '42501', null, 'a photo''s file cannot be swapped');
select tests.login_as('sita');
select throws_ok($$insert into public.partner_photos (partner_id, kind, storage_path)
  values (tests.val('shop')::uuid, 'work', tests.val('shop') || '/w9.jpg')$$, '42501', null, 'staff cannot add photos');
select is((select count(*)::int from public.partner_photos), 2, 'staff see their own shop''s photos');
select tests.login_as('xeno');
select is((select count(*)::int from public.partner_photos where partner_id = tests.val('shop')::uuid), 0,
  'a draft shop''s photos are hidden from others');
select tests.logout();

-- 40 work photos at most.
insert into public.partner_photos (partner_id, kind, storage_path)
SELECT tests.val('shop')::uuid, 'work', tests.val('shop') || '/bulk-' || n || '.jpg' from generate_series(1, 39) n;
select tests.login_as('olga');
select throws_like($$insert into public.partner_photos (partner_id, kind, storage_path)
  values (tests.val('shop')::uuid, 'work', tests.val('shop') || '/w41.jpg')$$, '%at most 40%', 'no more than 40 work photos');
select tests.logout();
delete from public.partner_photos where storage_path like '%/bulk-%';

-- ------------------------------------------------------------ submit
select tests.login_as('olga');
select throws_like($$select public.submit_shop(tests.val('shop')::uuid)$$, '%not ready to submit: hours%',
  'submit names the first missing item');
select tests.logout();
insert into public.partner_hours (partner_id, weekday, opens, closes) values (tests.val('shop')::uuid, 1, '10:00', '20:00');
insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, tests.val('blouse')::smallint, 'custom_order', 'quote_only', 7, 3);
insert into public.partner_photos (partner_id, kind, storage_path)
SELECT tests.val('shop')::uuid, k::public.photo_kind, tests.val('shop') || '/p' || n || '.jpg'
from unnest(array['inside', 'work', 'work', 'work']) with ordinality as t(k, n);
insert into public.partner_documents (partner_id, kind, storage_path, status) values
  (tests.val('shop')::uuid, 'id_proof', tests.val('shop') || '/id-old.jpg', 'rejected'),
  (tests.val('shop')::uuid, 'shop_proof', tests.val('shop') || '/shop.pdf', 'pending');
select tests.login_as('olga');
select results_eq($$select have, need, done from public.onboarding_checklist(tests.val('shop')::uuid) where item = 'work_photos'$$,
  $$values (4, 5, false)$$, 'the checklist counts work photos: 4 of 5');
select results_eq($$select done from public.onboarding_checklist(tests.val('shop')::uuid) where item = 'id_proof'$$,
  $$values (false)$$, 'a rejected ID proof does not count');
select results_eq($$select done from public.onboarding_checklist(tests.val('shop')::uuid) where item = 'services'$$,
  $$values (true)$$, 'a quote-only service counts as a price list');
select tests.logout();
insert into public.partner_photos (partner_id, kind, storage_path) values (tests.val('shop')::uuid, 'work', tests.val('shop') || '/p9.jpg');
insert into public.partner_documents (partner_id, kind, storage_path) values (tests.val('shop')::uuid, 'id_proof', tests.val('shop') || '/id.jpg');
select tests.login_as('olga');
select lives_ok($$select public.accept_agreement(tests.val('shop')::uuid, 'v0-draft', '{}')$$, 'the owner accepts the agreement');
select is((select count(*)::int from public.onboarding_checklist(tests.val('shop')::uuid) where required and not done), 0,
  'every required item is done (location still missing)');
select lives_ok($$select public.submit_shop(tests.val('shop')::uuid)$$, 'the owner submits once the checklist is done');
select results_eq($$select status::text from public.my_shops()$$, $$values ('submitted')$$, 'the shop shows as submitted');
select tests.logout();

-- ------------------------------------------------------------ live
select tests.make_live(tests.val('shop')::uuid);
select tests.as_anon();
select is((select count(*)::int from public.partner_photos where partner_id = tests.val('shop')::uuid), 7,
  'a live shop''s photos are public');
select tests.logout();

-- ------------------------------------------------------------ register with details (step 3)
select tests.login_as('xeno');
select tests.remember('full', public.create_shop('Zz Xeno Stitch', tests.val('patia')::int, 'Shop 4, Patia Square',
  array[tests.val('tailoring')::smallint], 'Opposite KIIT gate', 20.3548761, 85.8193245, '+916742555123')::text);
select results_eq($$select landmark, lat, lng, phone_public from public.partners where id = tests.val('full')::uuid$$,
  $$values ('Opposite KIIT gate'::text, 20.354876::numeric, 85.819325::numeric, '+916742555123'::text)$$,
  'registering saves landmark, the shop''s spot (6 decimals) and the shop phone');
select results_eq($$select done from public.onboarding_checklist(tests.val('full')::uuid) where item = 'location'$$,
  $$values (true)$$, 'a shop registered at the shop has its location ticked');
select is(public.create_shop('zz xeno stitch ', tests.val('patia')::int, 'Shop 4, Patia Square', array[tests.val('tailoring')::smallint])::text,
  tests.val('full'), 'the same registration sent again returns the first shop, not a duplicate');
select is((select count(*)::int from public.my_shops()), 1, 'still one shop after the retry');
select isnt(public.create_shop('Zz Xeno Stitch', tests.val('naya')::int, 'Plot 2, Nayapalli', array[tests.val('tailoring')::smallint])::text,
  tests.val('full'), 'a same-named shop in another area is a new shop (second branch)');
select throws_like($$select public.create_shop('Zz Half', tests.val('patia')::int, 'Plot 1, Patia', array[tests.val('tailoring')::smallint], null, 20.35, null)$$,
  '%both latitude and longitude%', 'half a location is refused');
select throws_ok($$select public.create_shop('Zz Bad Phone', tests.val('patia')::int, 'Plot 1, Patia', array[tests.val('tailoring')::smallint], null, null, null, '98765')$$,
  '23514', null, 'a malformed shop phone is refused');
select tests.logout();

select * from finish();
rollback;
