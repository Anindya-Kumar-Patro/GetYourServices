-- pgTAP: reviews, analytics events, account deletion.
begin;
create extension if not exists pgtap with schema extensions;

select plan(33);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- customer
select tests.create_user('cara', '+919800000003');   -- customer who leaves
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));
UPDATE public.profiles set display_name = 'Asha Mohanty' where id = tests.uid('asha');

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
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.logout();
select tests.login_as('cara');
select tests.remember('o3', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.logout();
UPDATE public.orders set status = 'completed', completed_at = now() where id in (tests.val('o1')::uuid, tests.val('o3')::uuid);

-- ------------------------------------------------------------ reviews
select tests.login_as('asha');
select throws_like($$select public.submit_review(tests.val('o2')::uuid, 5::smallint)$$, '%once it is completed%', 'only completed orders can be reviewed');
select throws_like($$select public.submit_review(tests.val('o1')::uuid, 5::smallint, 'x', array['someone/1.jpg'])$$, '%own uploads%',
  'review photos must be the reviewer''s own');
select tests.remember('r1', public.submit_review(tests.val('o1')::uuid, 4::smallint, 'Neatly folded, on time')::text);
select is((select reviewer_name from public.reviews where id = tests.val('r1')::uuid), 'Asha', 'only the first name is shown');
select throws_like($$select public.submit_review(tests.val('o1')::uuid, 5::smallint)$$, '%already has a review%', 'one review per order');
select throws_ok($$update public.reviews set rating = 5$$, '42501', null, 'a review cannot be edited directly');
select throws_ok($$select public.submit_review(tests.val('o1')::uuid, 9::smallint)$$, '23514', null, 'ratings are 1 to 5');
select tests.logout();

select tests.login_as('bina');
select throws_like($$select public.submit_review(tests.val('o1')::uuid, 1::smallint)$$, '%once it is completed%', 'nobody else can review the order');
select tests.logout();

select tests.login_as('sita');
select throws_ok($$select public.reply_to_review(tests.val('r1')::uuid, 'Thanks!')$$, '42501', null, 'staff cannot reply publicly');
select tests.logout();
select tests.login_as('olga');
select lives_ok($$select public.reply_to_review(tests.val('r1')::uuid, 'Thank you, Asha!')$$, 'the owner replies');
select throws_like($$select public.reply_to_review(tests.val('r1')::uuid, 'Again')$$, '%already replied%', 'once');
select lives_ok($$select public.flag_review(tests.val('r1')::uuid, 'Testing the flag')$$, 'the owner can flag a review');
select tests.logout();

select tests.as_anon();
select is((select count(*)::int from public.reviews where partner_id = tests.val('shop')::uuid), 1, 'a flagged review stays visible until admin decides');
select tests.logout();
select tests.login_as('boss', 'aal2');
select lives_ok($$select public.admin_moderate_review(tests.val('r1')::uuid, 'hidden', 'Testing moderation')$$, 'admin hides it');
select tests.logout();
select tests.as_anon();
select is((select count(*)::int from public.reviews where partner_id = tests.val('shop')::uuid), 0, 'a hidden review disappears from the shop page');
select tests.logout();
select tests.login_as('asha');
select is((select count(*)::int from public.reviews where id = tests.val('r1')::uuid), 1, 'the reviewer still sees their own review');
select tests.logout();

-- ------------------------------------------------------------ analytics
select tests.login_as('asha');
select lives_ok($$insert into public.analytics_events (user_id, app, name, props) values (tests.uid('asha'), 'customer', 'search', '{"group": "laundry", "query_length": 7}')$$,
  'safe events are logged');
select throws_ok($$insert into public.analytics_events (user_id, app, name, props) values (tests.uid('asha'), 'customer', 'search', '{"query": "blouse near patia"}')$$,
  '23514', null, 'free text keys are rejected');
select throws_ok($$insert into public.analytics_events (user_id, app, name, props) values (tests.uid('asha'), 'customer', 'cancel', '{"reason": "call me 9876543210"}')$$,
  '23514', null, 'long digit runs (phone numbers) are rejected');
select throws_ok($$insert into public.analytics_events (user_id, app, name, props) values (tests.uid('asha'), 'customer', 'bust_saved', '{}')$$,
  '23514', null, 'only known event names');
select throws_ok($$insert into public.analytics_events (user_id, app, name) values (tests.uid('bina'), 'customer', 'app_open')$$,
  '42501', null, 'events cannot be logged as someone else');
select is((select count(*)::int from public.analytics_events), 0, 'users cannot read events');
select tests.logout();
select tests.as_anon();
select lives_ok($$insert into public.analytics_events (app, name) values ('customer', 'app_open')$$, 'anon logs an anonymous app_open');
select tests.logout();

-- ------------------------------------------------------------ account deletion
select tests.login_as('asha');
select throws_like($$select public.request_account_deletion()$$, '%orders in progress%', 'deletion is blocked while an order is open');
select tests.logout();
select tests.login_as('olga');
select throws_like($$select public.request_account_deletion()$$, '%own a shop%', 'a shop owner cannot delete the account');
select tests.logout();

select tests.login_as('cara');
select tests.remember('cara_review', public.submit_review(tests.val('o3')::uuid, 5::smallint, 'Great')::text);
select ok(public.request_account_deletion() > now() + interval '23 hours', 'deletion is scheduled after a 24-hour grace period');
select lives_ok($$select public.cancel_account_deletion()$$, 'and can be cancelled');
select is((select count(*)::int from public.account_deletions), 0, 'cancelled');
SELECT public.request_account_deletion();
select tests.logout();

select is(private.process_account_deletions(), 0, 'nothing is deleted before the grace period ends');
UPDATE public.account_deletions set execute_after = now() - interval '1 minute' where user_id = tests.uid('cara');
select is(private.process_account_deletions(), 1, 'after it, the account is deleted');
select is((select count(*)::int from auth.users where id = tests.uid('cara')), 0, 'the auth user is gone');
select is((select count(*)::int from public.profiles where id = tests.uid('cara')), 0, 'with the profile');
select results_eq($$select customer_id, status::text from public.orders where id = tests.val('o3')::uuid$$,
  $$values (null::uuid, 'completed')$$, 'the shop keeps the order, without the person');
select is((select reviewer_name from public.reviews where id = tests.val('cara_review')::uuid), 'Former customer', 'the review is anonymised');

select * from finish();
rollback;
