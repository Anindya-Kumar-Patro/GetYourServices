-- pgTAP: storage buckets and who can upload/read what.
-- Uploads are simulated by inserting into storage.objects as the user (the
-- Storage API does the same under the user's role).
begin;
create extension if not exists pgtap with schema extensions;

select plan(21);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- other customer
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 50);
select tests.logout();
select tests.login_as('sita');
select tests.remember('j', public.accept_invite(tests.val('c1'))::text);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.login_as('asha');
select tests.remember('order', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', (SELECT id from public.services where partner_id = tests.val('shop')::uuid))))::text);
select tests.logout();

-- ------------------------------------------------------------ buckets
select results_eq($$select id, public from storage.buckets where id in ('work-photos', 'order-media', 'partner-docs', 'review-photos') order by id$$,
  $$values ('order-media', false), ('partner-docs', false), ('review-photos', true), ('work-photos', true)$$,
  'order media and documents are private; work and review photos are public');
select is((select file_size_limit from storage.buckets where id = 'partner-docs'), 10485760::bigint, 'documents up to 10 MB');
select ok((select 'application/pdf' = any (allowed_mime_types) from storage.buckets where id = 'partner-docs')
  and (select not ('application/pdf' = any (allowed_mime_types)) from storage.buckets where id = 'work-photos'), 'PDFs only for documents');
select is(private.path_uuid('not-a-uuid/x.jpg'), null, 'a path that does not start with an id matches nothing');

-- ------------------------------------------------------------ work photos
select tests.login_as('olga');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('work-photos', tests.val('shop') || '/front.jpg', tests.uid('olga'))$$,
  'the owner uploads a work photo');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('partner-docs', tests.val('shop') || '/id.jpg', tests.uid('olga'))$$,
  'the owner uploads an ID document');
select is((select count(*)::int from storage.objects where bucket_id = 'work-photos' and name like tests.val('shop') || '/%'), 1,
  'the owner sees the shop''s photo files (Storage needs this to delete them)');
select tests.logout();
select tests.login_as('sita');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('work-photos', tests.val('shop') || '/x.jpg', tests.uid('sita'))$$,
  '42501', null, 'staff cannot change the shop''s photos');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('partner-docs', tests.val('shop') || '/x.pdf', tests.uid('sita'))$$,
  '42501', null, 'staff cannot upload documents');
select is((select count(*)::int from storage.objects where bucket_id = 'partner-docs'), 0, 'staff cannot see documents');
select is((select count(*)::int from storage.objects where bucket_id = 'work-photos' and name like tests.val('shop') || '/%'), 0,
  'staff cannot list the shop''s photo files');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('order-media', tests.val('order') || '/received.jpg', tests.uid('sita'))$$,
  'staff adds a photo to an order');
select tests.logout();

-- ------------------------------------------------------------ order media and reviews
select tests.login_as('asha');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('order-media', tests.val('order') || '/design.jpg', tests.uid('asha'))$$,
  'the customer adds a design reference');
select is((select count(*)::int from storage.objects where bucket_id = 'order-media'), 2, 'the customer sees both order photos');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('review-photos', tests.uid('asha') || '/1.jpg', tests.uid('asha'))$$,
  'a reviewer uploads to their own folder');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('review-photos', tests.uid('bina') || '/1.jpg', tests.uid('asha'))$$,
  '42501', null, 'but not into someone else''s');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('work-photos', tests.val('shop') || '/fake.jpg', tests.uid('asha'))$$,
  '42501', null, 'customers cannot upload shop photos');
select tests.logout();

select tests.login_as('bina');
select is((select count(*)::int from storage.objects where bucket_id = 'order-media'), 0, 'another customer sees no order photos');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('order-media', tests.val('order') || '/x.jpg', tests.uid('bina'))$$,
  '42501', null, 'nor uploads to someone else''s order');
select tests.logout();

select tests.login_as('boss', 'aal2');
select is((select count(*)::int from storage.objects where bucket_id = 'partner-docs'), 1, 'an admin with MFA reads documents');
select tests.logout();
select tests.as_anon();
select throws_ok($$insert into storage.objects (bucket_id, name) values ('work-photos', tests.val('shop') || '/anon.jpg')$$,
  '42501', null, 'anon cannot upload');
select tests.logout();

select * from finish();
rollback;
