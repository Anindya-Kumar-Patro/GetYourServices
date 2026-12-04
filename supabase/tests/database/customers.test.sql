-- pgTAP: family members, measurements, sharing with shops.
begin;
create extension if not exists pgtap with schema extensions;

select plan(33);

-- ------------------------------------------------------------ fixtures
select tests.create_user('asha');                    -- customer
select tests.create_user('bina');                    -- another customer
select tests.create_user('olga', '+919811111111');   -- owner of shop 1
select tests.create_user('sita', '+919833333333');   -- staff of shop 1
select tests.create_user('rana', '+919866666666');   -- runner of shop 1
select tests.create_user('pia', '+919877777777');    -- owner of shop 2
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('blouse_t', (SELECT id::text from public.measurement_templates where slug = 'blouse'));
select tests.remember('shirt_t', (SELECT id::text from public.measurement_templates where slug = 'shirt'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Tailors', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('tailoring')::smallint])::text);
select tests.remember('code_sita', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
select tests.remember('code_rana', public.create_invite(tests.val('shop')::uuid, '+919866666666', 'runner'));
select tests.logout();
select tests.login_as('sita');
select tests.remember('j1', public.accept_invite(tests.val('code_sita'))::text);
select tests.logout();
select tests.login_as('rana');
select tests.remember('j2', public.accept_invite(tests.val('code_rana'))::text);
select tests.logout();
select tests.login_as('pia');
select tests.remember('shop2', public.create_shop('Pia Boutique', tests.val('patia')::int, 'Lane 3, Patia', array[tests.val('tailoring')::smallint])::text);
select tests.logout();

-- ------------------------------------------------------------ family
select tests.login_as('asha');
select lives_ok($$insert into public.family_members (customer_id, name, relation, gender) values (tests.uid('asha'), 'Asha', 'self', 'female')$$,
  'a customer adds themselves');
select throws_ok($$insert into public.family_members (customer_id, name, relation) values (tests.uid('asha'), 'Asha again', 'self')$$,
  '23505', null, 'only one "self" per customer');
select lives_ok($$insert into public.family_members (customer_id, name, relation, gender, age_band) values (tests.uid('asha'), 'Mitu', 'child', 'female', 'child')$$,
  'and a child');
select throws_ok($$insert into public.family_members (customer_id, name, relation) values (tests.uid('bina'), 'Not mine', 'other')$$,
  '42501', null, 'a customer cannot add to someone else''s family');
select tests.remember('me', (SELECT id::text from public.family_members where relation = 'self'));

-- ------------------------------------------------------------ measurements
select lives_ok($$insert into public.measurement_sets (family_member_id, template_id, "values") values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 860, "waist": 720, "shoulder": 360, "blouse_length": 380, "sleeve_length": 250}')$$, 'a customer saves blouse measurements in mm');
select tests.remember('m1', (SELECT id::text from public.measurement_sets where family_member_id = tests.val('me')::uuid));
select throws_like($$insert into public.measurement_sets (family_member_id, template_id, "values") values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 860, "waist": 720, "shoulder": 360, "blouse_length": 380}')$$, '%missing measurement sleeve_length%', 'required measurements must be present');
select throws_like($$insert into public.measurement_sets (family_member_id, template_id, "values") values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 86, "waist": 720, "shoulder": 360, "blouse_length": 380, "sleeve_length": 250}')$$, '%bust is out of range%', 'values outside the template range are rejected (cm typed as mm)');
select throws_like($$insert into public.measurement_sets (family_member_id, template_id, "values") values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 860.5, "waist": 720, "shoulder": 360, "blouse_length": 380, "sleeve_length": 250}')$$, '%out of range%', 'values are whole millimetres');
select throws_like($$insert into public.measurement_sets (family_member_id, template_id, "values") values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 860, "waist": 720, "shoulder": 360, "blouse_length": 380, "sleeve_length": 250, "inseam": 700}')$$, '%unknown measurement inseam%', 'unknown keys are rejected');
select lives_ok($$insert into public.measurement_sets (family_member_id, template_id, "values", supersedes_id) values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 870, "waist": 730, "shoulder": 360, "blouse_length": 380, "sleeve_length": 250}', tests.val('m1')::uuid)$$, 'a change is saved as a new version');
select is((select max(version) from public.measurement_sets where family_member_id = tests.val('me')::uuid), 2, 'the new version is 2');
select throws_ok($$insert into public.measurement_sets (family_member_id, template_id, "values", supersedes_id) values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 880, "waist": 730, "shoulder": 360, "blouse_length": 380, "sleeve_length": 250}', tests.val('m1')::uuid)$$, '23505', null,
  'a version can be superseded only once (no forks)');
select throws_like($$insert into public.measurement_sets (family_member_id, template_id, "values", supersedes_id) values (tests.val('me')::uuid, tests.val('shirt_t')::smallint,
  '{"chest": 900, "waist": 800, "shoulder": 420, "shirt_length": 700, "sleeve_length": 600}', (SELECT id from public.measurement_sets where version = 2))$$,
  '%same person and garment%', 'a version must keep the garment template');
select throws_ok($$update public.measurement_sets set notes = 'x'$$, '42501', null, 'measurements are never edited in place');
select tests.logout();

select tests.login_as('bina');
select is((select count(*)::int from public.family_members), 0, 'another customer sees nothing');
select is((select count(*)::int from public.measurement_sets), 0, 'nor any measurements');
select tests.logout();

-- ------------------------------------------------------------ sharing
select tests.login_as('sita');
select is((select count(*)::int from public.measurement_sets), 0, 'a shop sees nothing before sharing');
select tests.logout();

select tests.login_as('asha');
select lives_ok($$insert into public.measurement_shares (family_member_id, partner_id) values (tests.val('me')::uuid, tests.val('shop')::uuid)$$,
  'the customer shares her measurements with shop 1');
select throws_ok($$insert into public.measurement_shares (family_member_id, partner_id) values (tests.val('me')::uuid, tests.val('shop')::uuid)$$,
  '23505', null, 'one active share per person per shop');
select tests.logout();

select tests.login_as('sita');
select is((select count(*)::int from public.measurement_sets), 2, 'staff of the shop sees both versions');
select is((select name from public.family_members), 'Asha', 'and whose they are');
select is((select count(*)::int from public.family_members where relation = 'child'), 0, 'but not family members that were not shared');
select lives_ok($$insert into public.measurement_sets (family_member_id, template_id, "values", supersedes_id, measured_by_partner_id) values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 875, "waist": 735, "shoulder": 362, "blouse_length": 385, "sleeve_length": 255}', (SELECT id from public.measurement_sets where version = 2), tests.val('shop')::uuid)$$,
  'staff records a new version at the shop');
select throws_ok($$insert into public.measurement_sets (family_member_id, template_id, "values", measured_by_partner_id) values (tests.val('me')::uuid, tests.val('blouse_t')::smallint,
  '{"bust": 875, "waist": 735, "shoulder": 362, "blouse_length": 385, "sleeve_length": 255}', tests.val('shop2')::uuid)$$, '42501', null,
  'a shop cannot record measurements in another shop''s name');
select throws_ok($$insert into public.measurement_shares (family_member_id, partner_id) values (tests.val('me')::uuid, tests.val('shop')::uuid)$$, '42501', null,
  'a shop cannot share measurements itself');
select tests.logout();

select tests.login_as('rana');
select is((select count(*)::int from public.measurement_sets), 0, 'a runner does not see measurements');
select tests.logout();

select tests.login_as('pia');
select is((select count(*)::int from public.measurement_sets), 0, 'a shop it was not shared with sees nothing');
select tests.logout();

select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.measurement_sets), 0, 'admins cannot read measurements');
select tests.logout();

select tests.login_as('asha');
select is((select measured_by_partner_id from public.measurement_sets where version = 3), tests.val('shop')::uuid,
  'the customer sees which shop measured version 3');
select lives_ok($$update public.measurement_shares set revoked_at = now() where partner_id = tests.val('shop')::uuid$$, 'the customer revokes the share');
select throws_ok($$update public.measurement_shares set revoked_at = null$$, '42501', null, 'a share cannot be silently re-opened (share again instead)');
select tests.logout();

select tests.login_as('sita');
select is((select count(*)::int from public.measurement_sets), 0, 'after revoking, the shop sees nothing at once');
select tests.logout();

select tests.login_as('asha');
select lives_ok($$delete from public.family_members where relation = 'child'$$, 'a customer removes a family member');
select tests.logout();

select * from finish();
rollback;
