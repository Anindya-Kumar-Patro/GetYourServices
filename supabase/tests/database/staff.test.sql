-- pgTAP: staff management (Section 4, step 7).
begin;
create extension if not exists pgtap with schema extensions;

select plan(37);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('ravi', '+919822222222');   -- will join as staff
select tests.create_user('mani', '+919833333333');   -- will join as manager
select tests.create_user('xeno', '+919855555555');   -- outsider
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Zz Staff Tailors', tests.val('patia')::int, 'Plot 9, Patia',
  array[tests.val('tailoring')::smallint])::text);

-- ------------------------------------------------------------ shop code
select matches((select shop_code from public.partners where id = tests.val('shop')::uuid), '^[A-HJ-NP-Z2-9]{6}$',
  'every shop gets a 6-character shop code (no 0, O, 1, I or L)');
select throws_ok($$update public.partners set shop_code = 'AAAAAA' where id = tests.val('shop')::uuid$$, '42501', null,
  'the shop code cannot be changed');
select results_eq($$select shop_code from public.my_shops()$$,
  $$select shop_code from public.partners where id = tests.val('shop')::uuid$$, 'my_shops gives the shop code');
select isnt((select member_id from public.my_shops()), null, 'and my member id');

-- ------------------------------------------------------------ invites
select tests.remember('code_ravi', public.create_invite(tests.val('shop')::uuid, '+919822222222', 'staff',
  false, true, false, '  Ravi Kumar  '));
select tests.remember('code_mani', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'manager',
  true, true, true, 'Manisha'));
select throws_like($$select public.create_invite(tests.val('shop')::uuid, '+919844444444', 'staff', true)$$,
  '%only a manager%', 'only a manager can be allowed to change prices');
select tests.remember('code_ravi2', public.create_invite(tests.val('shop')::uuid, '+919822222222', 'staff',
  false, false, false, 'Ravi K'));
select results_eq($$select display_name, role::text, phone_last4 from public.shop_invites(tests.val('shop')::uuid) order by display_name$$,
  $$values ('Manisha'::text, 'manager'::text, '3333'::text), ('Ravi K', 'staff', '2222')$$,
  'open invites: a new invite for the same number replaces the old; only the last 4 digits are shown');

select tests.login_as('ravi');
select throws_like($$select public.accept_invite(tests.val('code_ravi'))$$, '%not valid%', 'the replaced code no longer works');
select is(public.accept_invite(tests.val('code_ravi2'))::text, tests.val('shop'), 'Ravi joins with the new code');
select results_eq($$select employee_code, display_name from public.partner_members where user_id = tests.uid('ravi')$$,
  $$values ('EMP-02'::text, 'Ravi K'::text)$$, 'he gets the next EMP ID and the name the owner gave');
select throws_ok($$select * from public.shop_staff(tests.val('shop')::uuid)$$, '42501', null, 'staff cannot see the staff list');
select throws_ok($$select * from public.shop_invites(tests.val('shop')::uuid)$$, '42501', null, 'nor the invites');
select tests.remember('ravi_member', (SELECT member_id::text from public.my_shops()));

select tests.login_as('mani');
select lives_ok($$select public.accept_invite(tests.val('code_mani'))$$, 'Manisha joins as manager');
select throws_ok($$select * from public.shop_staff(tests.val('shop')::uuid)$$, '42501', null,
  'a manager cannot see the staff list either (owner only)');
select throws_ok($$select public.create_invite(tests.val('shop')::uuid, '+919866666666', 'staff')$$, '42501', null,
  'nor invite people');

select tests.login_as('olga');
select throws_like($$select public.create_invite(tests.val('shop')::uuid, '+919822222222', 'staff')$$,
  '%already works%', 'inviting someone who already works at the shop is refused');
select results_eq($$select employee_code, display_name, role::text, status::text, has_password from public.shop_staff(tests.val('shop')::uuid)$$,
  $$values ('EMP-01'::text, null::text, 'owner'::text, 'active'::text, false),
           ('EMP-02', 'Ravi K', 'staff', 'active', false),
           ('EMP-03', 'Manisha', 'manager', 'active', false)$$,
  'the owner sees everyone with EMP ID, name, role and status');
select lives_ok($$select public.set_member_name(tests.val('ravi_member')::uuid, 'Ravi Kumar')$$, 'the owner renames an employee');
select throws_like($$select public.set_member_name(tests.val('ravi_member')::uuid, 'R')$$, '%2 to 60%', 'names are 2 to 60 characters');

-- ------------------------------------------------------------ masked Aadhaar
select tests.remember('ravi_path', tests.val('shop') || '/staff/' || tests.val('ravi_member') || '/a1.jpg');
select tests.login_as('ravi');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('partner-docs', tests.val('ravi_path'), tests.uid('ravi'))$$,
  'an employee uploads their own ID to their staff folder');
select throws_ok($$insert into storage.objects (bucket_id, name, owner)
  values ('partner-docs', tests.val('shop') || '/staff/' || gen_random_uuid() || '/x.jpg', tests.uid('ravi'))$$,
  '42501', null, 'but not into anyone else''s folder');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('partner-docs', tests.val('shop') || '/id.jpg', tests.uid('ravi'))$$,
  '42501', null, 'nor the shop''s own documents');
select throws_like($$select public.save_employee_id(tests.val('ravi_member')::uuid, tests.val('ravi_path'), '4821', false)$$,
  '%agree%', 'saving needs the employee''s consent');
select throws_like($$select public.save_employee_id(tests.val('ravi_member')::uuid, tests.val('ravi_path'), '48211', true)$$,
  '%last 4%', 'only the last 4 digits, never more');
select is(public.save_employee_id(tests.val('ravi_member')::uuid, tests.val('ravi_path'), '4821', true), null,
  'saved (nothing replaced)');
select tests.login_as('mani');
select is((select count(*)::int from public.employee_ids), 0, 'a manager cannot see another employee''s ID');
select is((select count(*)::int from storage.objects where bucket_id = 'partner-docs'), 0, 'nor the file');
select tests.login_as('olga');
select results_eq($$select employee_code, id_last4 from public.shop_staff(tests.val('shop')::uuid) where id_last4 is not null$$,
  $$values ('EMP-02'::text, '4821'::text)$$, 'the owner sees the last 4 digits on the staff list');

-- ------------------------------------------------------------ remove keeps history
select lives_ok($$select public.update_member(tests.val('ravi_member')::uuid, 'staff', 'removed', false, false, false)$$,
  'the owner removes Ravi');
select ok((select delete_after between now() + interval '89 days' and now() + interval '91 days'
           from public.employee_ids where member_id = tests.val('ravi_member')::uuid),
  'his ID copy is due for deletion in 90 days');
select results_eq($$select employee_code, status::text from public.shop_staff(tests.val('shop')::uuid) where display_name = 'Ravi Kumar'$$,
  $$values ('EMP-02'::text, 'removed'::text)$$, 'he stays on the list as removed, with his EMP ID');
select tests.login_as('ravi');
select is((select count(*)::int from public.my_shops()), 0, 'and his access stopped at once');
select tests.login_as('olga');
SELECT public.update_member(tests.val('ravi_member')::uuid, 'staff', 'active', false, false, false);
select is((select delete_after from public.employee_ids where member_id = tests.val('ravi_member')::uuid), null,
  'bringing him back stops the clock');

-- ------------------------------------------------------------ password sign-in check
select throws_ok($$select * from public.staff_login_check('AAAAAA', 'EMP-02', '1.2.3.4')$$, '42501', null,
  'apps cannot call the sign-in lookup');
select tests.logout();
UPDATE auth.users set encrypted_password = 'x' where id = tests.uid('ravi');
SELECT set_config('tests.code', (SELECT shop_code from public.partners where id = tests.val('shop')::uuid), true);
set local role service_role;
select results_eq($$select outcome, phone from public.staff_login_check(lower(current_setting('tests.code')), ' emp-02 ', '1.2.3.4')$$,
  $$values ('ok'::text, '919822222222'::text)$$, 'the sign-in function finds the employee by shop code + EMP ID (any case)');
select results_eq($$select outcome from public.staff_login_check(current_setting('tests.code'), 'EMP-03', '1.2.3.4')$$,
  $$values ('unknown'::text)$$, 'someone without a password is treated like a wrong guess');
SELECT public.staff_login_record(current_setting('tests.code'), 'EMP-02', '1.2.3.4', false) from generate_series(1, 5);
select results_eq($$select outcome, phone from public.staff_login_check(current_setting('tests.code'), 'EMP-02', '1.2.3.4')$$,
  $$values ('limited'::text, null::text)$$, 'after 5 misses in 15 minutes the EMP ID is locked for a while');
select results_eq($$select count(*)::int from public.due_employee_ids()$$, $$values (0)$$,
  'the clean-up job sees no IDs due yet');
reset role;

select * from finish();
rollback;
