-- pgTAP: saved shops (favourite_shops, saved_shops).
begin;
create extension if not exists pgtap with schema extensions;

select plan(17);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- customer
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('one', public.create_shop('Zz Fav One', tests.val('patia')::int, 'Plot 1, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('two', public.create_shop('Zz Fav Two', tests.val('patia')::int, 'Plot 2, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('draft', public.create_shop('Zz Fav Draft', tests.val('patia')::int, 'Plot 3, Patia', array[tests.val('laundry')::smallint])::text);
select tests.logout();
select tests.make_live(tests.val('one')::uuid);
select tests.make_live(tests.val('two')::uuid);

-- ------------------------------------------------------------ saving
select tests.login_as('asha');
select lives_ok($$insert into public.favourite_shops (partner_id) values (tests.val('one')::uuid)$$,
  'a customer saves a live shop');
select throws_ok($$insert into public.favourite_shops (partner_id) values (tests.val('one')::uuid)$$,
  '23505', null, 'a shop is saved once');
select throws_ok($$insert into public.favourite_shops (partner_id) values (tests.val('draft')::uuid)$$,
  '42501', null, 'only live shops can be saved');
select throws_ok(format($$insert into public.favourite_shops (customer_id, partner_id) values (%L, %L)$$,
  tests.uid('bina'), tests.val('two')),
  '42501', null, 'nobody saves for someone else');
select throws_ok($$update public.favourite_shops set created_at = now()$$, '42501', null, 'saves cannot be edited');
select tests.logout();

-- Two saves with known order: one yesterday, two now.
UPDATE public.favourite_shops set created_at = now() - interval '1 day' where partner_id = tests.val('one')::uuid;
select tests.login_as('asha');
INSERT into public.favourite_shops (partner_id) values (tests.val('two')::uuid);

select is(array(select s.shop_name from public.saved_shops(tests.val('patia')::int) s),
  array['Zz Fav Two', 'Zz Fav One'], 'newest save first');
select is((select s.distance_m from public.saved_shops(tests.val('patia')::int) s where s.id = tests.val('one')::uuid), 0,
  'distance from the chosen area');
select ok((select s.saved_at from public.saved_shops(tests.val('patia')::int) s where s.id = tests.val('two')::uuid) is not null,
  'saved time comes with each shop');
select tests.logout();

-- ------------------------------------------------------------ privacy
select tests.login_as('bina');
select is((select count(*)::int from public.favourite_shops), 0, 'customers never see each other''s saves');
select is((select count(*)::int from public.saved_shops(tests.val('patia')::int)), 0, 'nor through saved_shops');
DELETE from public.favourite_shops where partner_id = tests.val('one')::uuid;
select tests.logout();

select tests.login_as('olga');
select is((select count(*)::int from public.favourite_shops), 0, 'the shop never sees who saved it');
select tests.logout();

select tests.login_as('boss');
select is((select count(*)::int from public.favourite_shops), 0, 'admins do not see saves either');
select tests.logout();

select tests.as_anon();
select throws_ok($$select count(*) from public.favourite_shops$$, '42501', null, 'anon has no access');
select tests.logout();

-- ------------------------------------------------------------ not live
UPDATE public.partners set status = 'suspended' where id = tests.val('one')::uuid;
select tests.login_as('asha');
select is((select count(*)::int from public.saved_shops(tests.val('patia')::int)), 1, 'a shop that is not live drops out of the list');
select is((select count(*)::int from public.favourite_shops), 2, 'but the save is kept');
select tests.logout();
UPDATE public.partners set status = 'live' where id = tests.val('one')::uuid;

-- ------------------------------------------------------------ removing
select tests.login_as('asha');
DELETE from public.favourite_shops where partner_id = tests.val('one')::uuid;
select is(array(select s.shop_name from public.saved_shops(tests.val('patia')::int) s), array['Zz Fav Two'],
  'bina''s delete did nothing; asha removes her own save');
select tests.logout();

select tests.login_as('bina');
INSERT into public.favourite_shops (partner_id) values (tests.val('two')::uuid);
select tests.logout();
DELETE from public.partners where id = tests.val('two')::uuid;
select is((select count(*)::int from public.favourite_shops), 0, 'saves go with a deleted shop');

select * from finish();
rollback;
