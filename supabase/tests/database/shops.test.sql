-- pgTAP: shops, members, invites, permissions, commission, admin actions.
begin;
create extension if not exists pgtap with schema extensions;

select plan(84);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('mani', '+919822222222');   -- manager (edit prices)
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('quin', '+919844444444');   -- staff (send quotes)
select tests.create_user('xeno', '+919855555555');   -- outsider with a phone
select tests.create_user('asha');                    -- customer, no phone yet
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));

-- ------------------------------------------------------------ categories
select is((select count(*)::int from public.service_categories), 7, 'seven service categories are seeded (shoe laundry added 2026-12-06)');
select ok((select flow_types = '{catalogue}' from public.service_categories where slug = 'fabric'), 'fabric uses the catalogue flow');

-- ------------------------------------------------------------ registering
select tests.login_as('asha');
select throws_like($$select public.create_shop('Asha Stitch', tests.val('patia')::int, 'Lane 4, Patia', array[tests.val('tailoring')::smallint])$$,
  '%verify your mobile%', 'registering a shop needs a verified mobile');
select tests.logout();

select tests.as_anon();
select throws_ok($$select public.create_shop('X', 1, 'Lane 4, Patia', array[1::smallint])$$, '42501', null,
  'anon cannot call shop functions');
select tests.logout();

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Tailors', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('tailoring')::smallint])::text);
select ok(tests.val('shop') is not null, 'an owner registers a shop');
select results_eq($$select role::text, employee_code from public.partner_members where partner_id = tests.val('shop')::uuid$$,
  $$values ('owner', 'EMP-01')$$, 'the registrant is the owner, EMP-01');
select results_eq($$select status::text, city_id from public.partners where id = tests.val('shop')::uuid$$,
  $$select 'draft', id from public.cities where code = 'BBS'$$, 'a new shop is a draft in the area''s city');
select is((select rate_bps from public.commission_rates where partner_id = tests.val('shop')::uuid), 1000,
  'the default commission is 10 %');
select ok((select slug ~ '^olga-tailors-[0-9a-f]{5}$' from public.partners where id = tests.val('shop')::uuid), 'the slug comes from the name');
select results_eq($$select count(*)::int from public.partner_categories where partner_id = tests.val('shop')::uuid$$, $$values (1)$$,
  'the chosen category is saved');
select tests.logout();

select tests.as_anon();
select is((select count(*)::int from public.partners where id = tests.val('shop')::uuid), 0, 'anon cannot see a draft shop');
select tests.logout();
select tests.login_as('xeno');
select is((select count(*)::int from public.partners where id = tests.val('shop')::uuid), 0, 'an outsider cannot see a draft shop');
select tests.logout();

-- ------------------------------------------------------------ invites
select tests.login_as('olga');
select tests.remember('code_mani', public.create_invite(tests.val('shop')::uuid, '+919822222222', 'manager', p_can_edit_prices => true));
select tests.remember('code_sita', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
select tests.remember('code_quin', public.create_invite(tests.val('shop')::uuid, '+919844444444', 'staff', p_can_send_quotes => true));
select ok(tests.val('code_mani') ~ '^[A-HJ-NP-Z2-9]{8}$', 'invite codes are 8 unambiguous characters');
select throws_like($$select public.create_invite(tests.val('shop')::uuid, '+919855555555', 'owner')$$,
  '%ownership is transferred by admin%', 'nobody can be invited as owner');
select is((select count(*)::int from public.partner_invites where partner_id = tests.val('shop')::uuid), 3, 'the owner sees the invites');
select throws_ok($$select code_hash from public.partner_invites$$, '42501', null, 'the code hash is never readable');
select tests.logout();

select tests.login_as('xeno');
select throws_like($$select public.accept_invite(tests.val('code_mani'))$$, '%not valid for this number%',
  'a code is useless on another person''s number');
select tests.logout();

select tests.login_as('mani');
select throws_like($$select public.accept_invite('AAAAAAAA')$$, '%not valid%', 'a wrong code is rejected');
select is(public.accept_invite(lower(tests.val('code_mani'))), tests.val('shop')::uuid, 'the invitee joins with their code (any case)');
select throws_like($$select public.accept_invite(tests.val('code_mani'))$$, '%not valid%', 'a code works once');
select tests.logout();
select tests.login_as('sita');
select ok(public.accept_invite(tests.val('code_sita')) is not null, 'staff joins');
select tests.logout();
select tests.login_as('quin');
select ok(public.accept_invite(tests.val('code_quin')) is not null, 'staff with quotes joins');
select tests.logout();

select results_eq($$select employee_code, role::text from public.partner_members where partner_id = tests.val('shop')::uuid order by employee_code$$,
  $$values ('EMP-01', 'owner'), ('EMP-02', 'manager'), ('EMP-03', 'staff'), ('EMP-04', 'staff')$$,
  'employee codes are numbered in joining order');

-- ------------------------------------------------------------ permission matrix
select tests.claims_for('olga');
select ok(private.has_shop_permission(tests.val('shop')::uuid, 'view_money') and private.has_shop_permission(tests.val('shop')::uuid, 'manage_staff')
  and private.has_shop_permission(tests.val('shop')::uuid, 'edit_prices'), 'owner: money, staff, prices');
select tests.claims_for('mani');
select ok(private.has_shop_permission(tests.val('shop')::uuid, 'edit_prices'), 'manager with the toggle edits prices');
select ok(private.has_shop_permission(tests.val('shop')::uuid, 'edit_hours') and private.has_shop_permission(tests.val('shop')::uuid, 'send_quotes'),
  'manager: hours and quotes');
select ok(not private.has_shop_permission(tests.val('shop')::uuid, 'view_money') and not private.has_shop_permission(tests.val('shop')::uuid, 'manage_staff')
  and not private.has_shop_permission(tests.val('shop')::uuid, 'manage_documents'), 'manager: no money, staff or documents');
select ok(not private.has_shop_permission(tests.val('shop')::uuid, 'see_customer_phone'), 'manager without the toggle: no customer phones');
select tests.claims_for('sita');
select ok(private.has_shop_permission(tests.val('shop')::uuid, 'update_orders') and private.has_shop_permission(tests.val('shop')::uuid, 'respond_requests'),
  'staff: orders and requests');
select ok(not private.has_shop_permission(tests.val('shop')::uuid, 'send_quotes') and not private.has_shop_permission(tests.val('shop')::uuid, 'edit_prices')
  and not private.has_shop_permission(tests.val('shop')::uuid, 'edit_hours'), 'staff: no quotes, prices or hours');
select tests.claims_for('quin');
select ok(private.has_shop_permission(tests.val('shop')::uuid, 'send_quotes'), 'staff with the toggle sends quotes');
select tests.claims_for('xeno');
select ok(not private.has_shop_permission(tests.val('shop')::uuid, 'view_shop'), 'an outsider has no permissions');
select ok(not private.has_shop_permission(tests.val('shop')::uuid, 'something_else'), 'unknown permissions are denied');
select tests.logout();

-- ------------------------------------------------------------ what each role sees and edits
select tests.login_as('sita');
select is((select count(*)::int from public.partner_members where partner_id = tests.val('shop')::uuid), 4, 'staff sees the team');
select is((select count(*)::int from public.partners where id = tests.val('shop')::uuid), 1, 'staff sees their draft shop');
select is((select count(*)::int from public.commission_rates), 0, 'staff cannot see commission');
select is((select count(*)::int from public.partner_private), 0, 'staff cannot see UPI / GST details');
select is((select count(*)::int from public.partner_invites), 0, 'staff cannot see invites');
select results_eq($$with u as (update public.partners set description = 'x' where id = tests.val('shop')::uuid returning 1) select count(*)::int from u$$,
  $$values (0)$$, 'staff cannot edit the shop profile');
select throws_ok($$insert into public.partner_hours (partner_id, weekday, opens, closes) values (tests.val('shop')::uuid, 1, '10:00', '20:00')$$,
  '42501', null, 'staff cannot change hours');
select tests.logout();

select tests.login_as('mani');
select lives_ok($$update public.partners set description = 'Blouses and kurtas since 1998' where id = tests.val('shop')::uuid$$,
  'a manager edits the shop profile');
select throws_ok($$update public.partners set status = 'live' where id = tests.val('shop')::uuid$$, '42501', null,
  'nobody in the shop can set its status');
select throws_ok($$update public.partners set women_tailors_verified_at = now() where id = tests.val('shop')::uuid$$, '42501', null,
  'nobody in the shop can verify their own badge');
select lives_ok($$insert into public.partner_hours (partner_id, weekday, opens, closes) values
  (tests.val('shop')::uuid, 1, '10:00', '13:30'), (tests.val('shop')::uuid, 1, '15:00', '20:00')$$,
  'a manager sets hours with a lunch break');
select throws_ok($$insert into public.partner_hours (partner_id, weekday, opens, closes) values (tests.val('shop')::uuid, 1, '12:00', '16:00')$$,
  '23P01', null, 'overlapping hours are rejected');
select throws_ok($$insert into public.partner_hours (partner_id, weekday, opens, closes) values (tests.val('shop')::uuid, 2, '20:00', '10:00')$$,
  '23514', null, 'closing before opening is rejected');
select is((select count(*)::int from public.partner_private), 0, 'a manager cannot see UPI / GST details');
select throws_ok($$select public.submit_shop(tests.val('shop')::uuid)$$, '42501', null, 'a manager cannot submit the shop');
select tests.logout();

select tests.login_as('olga');
select lives_ok($$update public.partner_private set upi_id = 'olgatailors@okaxis' where partner_id = tests.val('shop')::uuid$$,
  'the owner sets the UPI id');
select throws_ok($$update public.partner_private set upi_id = 'not a upi' where partner_id = tests.val('shop')::uuid$$, '23514', null,
  'UPI ids are format-checked');
select lives_ok($$insert into public.partner_documents (partner_id, kind, storage_path) values
  (tests.val('shop')::uuid, 'id_proof', tests.val('shop') || '/id.jpg')$$, 'the owner uploads an ID document');
select throws_like($$select public.submit_shop(tests.val('shop')::uuid)$$, '%not ready to submit: services%',
  'submitting names the first thing missing');
select tests.logout();
-- The rest of the checklist (tested in onboarding.test.sql).
insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
SELECT tests.val('shop')::uuid, g.category_id, g.id, 'custom_order', 'fixed', 45000, 5, 4
from public.garment_types g where g.category_id = tests.val('tailoring')::smallint limit 1;
insert into public.partner_photos (partner_id, kind, storage_path)
SELECT tests.val('shop')::uuid, k::public.photo_kind, tests.val('shop') || '/' || k || n || '.jpg'
from unnest(array['front', 'inside', 'work', 'work', 'work', 'work', 'work']) with ordinality as t(k, n);
insert into public.partner_documents (partner_id, kind, storage_path) values
  (tests.val('shop')::uuid, 'shop_proof', tests.val('shop') || '/shop.jpg');
select tests.login_as('olga');
select throws_like($$select public.submit_shop(tests.val('shop')::uuid)$$, '%agreement%', 'submitting needs the agreement');
select ok(public.agreement_needed(tests.val('shop')::uuid), 'the agreement is needed before the first acceptance');
select lives_ok($$select public.accept_agreement(tests.val('shop')::uuid, '2026-12', '{"app": "pro 0.1.0"}')$$, 'the owner accepts the agreement');
select ok(not public.agreement_needed(tests.val('shop')::uuid), 'no agreement needed after accepting');
select lives_ok($$select public.submit_shop(tests.val('shop')::uuid)$$, 'the owner submits the shop');
select tests.logout();

select tests.login_as('mani');
select is((select count(*)::int from public.partner_documents), 0, 'a manager cannot see documents');
select tests.logout();

-- ------------------------------------------------------------ admin actions
select tests.login_as('boss');
select throws_ok($$select public.admin_set_shop_status(tests.val('shop')::uuid, 'live', 'checked')$$, '42501', null,
  'admin actions need MFA');
select tests.login_as('boss', 'aal2');
select throws_like($$select public.admin_set_shop_status(tests.val('shop')::uuid, 'live', '')$$, '%reason%', 'admin actions need a reason');
select lives_ok($$select public.admin_set_shop_status(tests.val('shop')::uuid, 'live', 'documents checked in person')$$, 'admin approves the shop');
select throws_like($$select public.admin_set_shop_status(tests.val('shop')::uuid, 'draft', 'oops')$$, '%cannot move%', 'invalid status moves are rejected');
select is((select count(*)::int from public.audit_log where entity_id = tests.val('shop') and action = 'shop_status'), 1,
  'the approval is in the audit log');
select throws_ok($$select public.admin_set_commission(tests.val('shop')::uuid, 1300, current_date + 1, 'too high')$$, '23514', null,
  'commission stays within 8-12 %');
select throws_like($$select public.admin_set_commission(tests.val('shop')::uuid, 1200, current_date - 5, 'backdated')$$, '%past%',
  'a rate cannot start in the past');
select lives_ok($$select public.admin_set_commission(tests.val('shop')::uuid, 1200, (now() at time zone 'Asia/Kolkata')::date, 'agreed by phone')$$,
  'admin sets 12 % from today');
select tests.logout();

select tests.login_as('olga');
select ok(public.agreement_needed(tests.val('shop')::uuid), 'a rate increase needs the agreement again');
select throws_ok($$insert into public.commission_rates (partner_id, rate_bps, effective_from, reason) values (tests.val('shop')::uuid, 800, current_date, 'me')$$,
  '42501', null, 'shops cannot set their own commission');
select lives_ok($$update public.partners set women_tailors_declared = true where id = tests.val('shop')::uuid$$, 'the shop declares women tailors');
select tests.logout();

select tests.as_anon();
select is((select count(*)::int from public.partners where id = tests.val('shop')::uuid), 1, 'anon sees the live shop');
select is((select count(*)::int from public.partner_hours where partner_id = tests.val('shop')::uuid), 2, 'anon sees a live shop''s hours');
select tests.logout();

select tests.login_as('boss', 'aal2');
select lives_ok($$select public.admin_verify_women_tailors(tests.val('shop')::uuid, true, 'visited the shop')$$, 'admin verifies women tailors');
select tests.logout();
select ok((select women_tailors_verified_at is not null from public.partners where id = tests.val('shop')::uuid), 'the shop shows the Verified badge');

select tests.login_as('mani');
SELECT 1 from public.partners;  -- no-op keeps the session warm
update public.partners set shop_name = 'Olga Tailors & Boutique' where id = tests.val('shop')::uuid;
update public.partners set women_tailors_declared = false where id = tests.val('shop')::uuid;
select tests.logout();
select ok((select review_requested_at is not null from public.partners where id = tests.val('shop')::uuid),
  'renaming a live shop sends it for admin review');
select ok((select women_tailors_verified_at is null from public.partners where id = tests.val('shop')::uuid),
  'withdrawing the declaration removes the badge');

-- ------------------------------------------------------------ staff changes
select tests.login_as('olga');
select lives_ok($$select public.update_member((SELECT id from public.partner_members where user_id = tests.uid('sita')), 'staff', 'paused', false, false, false)$$,
  'the owner pauses a staff member');
select throws_like($$select public.update_member((SELECT id from public.partner_members where user_id = tests.uid('olga')), 'manager', 'active', false, false, false)$$,
  '%admin only%', 'the owner cannot demote themselves');
select throws_like($$select public.leave_shop(tests.val('shop')::uuid)$$, '%cannot leave%', 'an owner cannot just leave');
select tests.logout();

select tests.login_as('sita');
select is((select count(*)::int from public.partner_members), 0, 'a paused member loses access at once');
select tests.logout();

select tests.login_as('mani');
select throws_ok($$select public.update_member((SELECT id from public.partner_members where user_id = tests.uid('quin')), 'manager', 'active', true, true, true)$$,
  '42501', null, 'a manager cannot change staff');
select tests.logout();

select tests.login_as('quin');
select lives_ok($$select public.leave_shop(tests.val('shop')::uuid)$$, 'staff can leave a shop');
select tests.logout();

-- ------------------------------------------------------------ ownership transfer
select tests.login_as('boss', 'aal2');
select lives_ok($$select public.admin_transfer_ownership(tests.val('shop')::uuid, tests.uid('mani'), 'sold the shop, ID checked')$$,
  'admin transfers ownership');
select tests.logout();
select results_eq($$select user_id from public.partner_members where partner_id = tests.val('shop')::uuid and role = 'owner' and status = 'active'$$,
  array[tests.uid('mani')], 'the new owner is the only active owner');
select tests.claims_for('olga');
select ok(not private.has_shop_permission(tests.val('shop')::uuid, 'view_shop'), 'the old owner loses access');
select tests.logout();

select * from finish();
rollback;
