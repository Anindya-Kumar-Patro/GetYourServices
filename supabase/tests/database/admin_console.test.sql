-- pgTAP: the admin website's functions (Section 4, step 8).
begin;
create extension if not exists pgtap with schema extensions;

select plan(26);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('ravi', '+919822222222');   -- staff
select tests.create_user('asha', '+919877777777');   -- customer
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('naya', (SELECT id::text from public.areas where slug = 'nayapalli'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
UPDATE public.profiles set display_name = 'Olga Owner' where id = tests.uid('olga');
UPDATE public.profiles set display_name = 'Asha Zz Customer' where id = tests.uid('asha');
select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Admin Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);
select tests.logout();
insert into public.partner_members (partner_id, user_id, role, status, employee_code, display_name) values
  (tests.val('shop')::uuid, tests.uid('ravi'), 'staff', 'active', 'EMP-02', 'Ravi');
select tests.remember('ravi_member', (SELECT id::text from public.partner_members where user_id = tests.uid('ravi')));
UPDATE public.partners set status = 'submitted', submitted_at = now() where id = tests.val('shop')::uuid;
insert into public.partner_documents (partner_id, kind, storage_path) values
  (tests.val('shop')::uuid, 'id_proof', tests.val('shop') || '/id.pdf');

-- ------------------------------------------------------------ who may call
select tests.login_as('olga');
select throws_ok($$select * from public.admin_dashboard()$$, '42501', null, 'a shop owner is not an admin');
select tests.login_as('boss');
select throws_ok($$select * from public.admin_dashboard()$$, '42501', null, 'an admin without the authenticator step gets nothing');
select tests.as_anon();
select throws_ok($$select * from public.admin_shops()$$, '42501', null, 'anon cannot call admin functions');
select tests.login_as('boss', 'aal2');

-- ------------------------------------------------------------ reads
select ok((select shops_waiting >= 1 and documents_pending >= 1 from public.admin_dashboard()),
  'the dashboard counts shops waiting and documents to check');
select results_eq($$select shop_name, owner_name, owner_phone, documents_pending from public.admin_shops('submitted', 'zz admin')$$,
  $$values ('Zz Admin Tailors'::text, 'Olga Owner'::text, '+919811111111'::text, 1)$$,
  'the shop list shows the owner, their number and pending documents');
select is((select count(*)::int from public.admin_shops(null, (SELECT shop_code from public.partners where id = tests.val('shop')::uuid))), 1,
  'shops can be found by shop code');
select is((select count(*)::int from public.admin_shops(null, '1111111')), 1, 'or by the owner''s number');
select is((select count(*)::int from public.admin_people('customers', 'zz customer')), 1, 'customers can be searched by name');
select is((select count(*)::int from public.admin_people('customers', 'olga')), 0, 'a shop owner is not listed as a customer');
select results_eq($$select jsonb_array_length(shops), shops -> 0 ->> 'employee_code' from public.admin_people('shop', 'EMP-02', 500) where user_id = tests.uid('ravi')$$,
  $$values (1, 'EMP-02'::text)$$, 'shop people can be found by EMP ID, with their shops');
select results_eq($$select employee_code, display_name, phone from public.admin_shop_staff(tests.val('shop')::uuid)$$,
  $$values ('EMP-01'::text, 'Olga Owner'::text, '+919811111111'::text), ('EMP-02', 'Ravi', '+919822222222')$$,
  'an admin sees a shop''s staff with their numbers');
select throws_ok($$select * from public.admin_people('everyone')$$, 'P0001', null, 'people lists are customers or shop');

-- ------------------------------------------------------------ changes
select throws_ok($$select public.admin_update_shop(tests.val('shop')::uuid, '{"shop_name": "Zz New"}', ' ')$$,
  '22023', null, 'every change needs a reason');
select throws_like($$select public.admin_update_shop(tests.val('shop')::uuid, '{"status": "live"}', 'typo')$$,
  '%cannot change status%', 'status has its own function');
select lives_ok($$select public.admin_update_shop(tests.val('shop')::uuid,
  jsonb_build_object('shop_name', 'Zz Admin Tailoring', 'area_id', tests.val('naya')::int, 'languages', '["or","hi"]'::jsonb),
  'Owner asked on the phone')$$, 'an admin edits name, area and languages');
select results_eq($$select shop_name, area_id, languages from public.partners where id = tests.val('shop')::uuid$$,
  $$values ('Zz Admin Tailoring'::text, tests.val('naya')::int, '{or,hi}'::text[])$$, 'the shop changed');
select results_eq($$select action, before ->> 'shop_name', after ->> 'shop_name', reason from public.audit_log
                   where entity_id = tests.val('shop') and action = 'admin_update_shop'$$,
  $$values ('admin_update_shop'::text, 'Zz Admin Tailors'::text, 'Zz Admin Tailoring'::text, 'Owner asked on the phone'::text)$$,
  'the audit log keeps before, after and the reason');
select lives_ok($$select public.admin_update_shop_private(tests.val('shop')::uuid, '{"gst_number": "21aaaaa0000a1z5"}', 'From the certificate')$$,
  'an admin records the GST number (upper-cased)');
select is((select gst_number from public.partner_private where partner_id = tests.val('shop')::uuid), '21AAAAA0000A1Z5', 'saved');
select throws_ok($$select public.admin_update_shop_private(tests.val('shop')::uuid, '{"gst_number": "nonsense"}', 'test')$$,
  '23514', null, 'an invalid GST number is refused');
select lives_ok($$select public.admin_update_profile(tests.uid('asha'), '{"display_name": "Asha Das"}', 'Spelling fix')$$,
  'an admin fixes a customer''s name');
select throws_like($$select public.admin_update_profile(tests.uid('asha'), '{"phone": "+919800000000"}', 'x y')$$,
  '%cannot change phone%', 'but not the phone (that is the sign-in)');
select lives_ok($$select public.admin_set_member(tests.val('ravi_member')::uuid, 'staff', 'paused', false, false, false, null, 'Complaint under review')$$,
  'an admin pauses an employee');
select throws_like($$select public.admin_set_member((SELECT id from public.partner_members where user_id = tests.uid('olga')), 'staff', 'active', false, false, false, null, 'nope')$$,
  '%ownership%', 'the owner is changed only through the ownership transfer');

-- reports
select tests.logout();
insert into public.shop_reports (partner_id, reporter_id, reason, note) values
  (tests.val('shop')::uuid, tests.uid('asha'), 'wrong_details', 'Wrong address');
select tests.login_as('boss', 'aal2');
select lives_ok($$select public.admin_resolve_report((SELECT id from public.shop_reports where partner_id = tests.val('shop')::uuid), 'actioned', 'Address corrected with the owner')$$,
  'an admin closes a report with a note');
select results_eq($$select status, resolution_note, reviewed_by from public.shop_reports where partner_id = tests.val('shop')::uuid$$,
  $$values ('actioned'::text, 'Address corrected with the owner'::text, tests.uid('boss'))$$, 'the report records who closed it and how');
select tests.logout();

select * from finish();
rollback;
