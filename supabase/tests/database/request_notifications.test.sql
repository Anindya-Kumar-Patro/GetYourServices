-- pgTAP: Section 5 step 3 — request events notify the right people, and the
-- push queue (claim, report, retry, dead tokens) works for the service role
-- only.
begin;
create extension if not exists pgtap with schema extensions;

select plan(23);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('asha', '+919800000001');   -- customer
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
UPDATE public.partners set pickup_enabled = true, pickup_radius_km = 5 where id = tests.val('shop')::uuid;
select tests.logout();
select tests.login_as('sita');
SELECT public.accept_invite(tests.val('c1'));
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

-- ------------------------------------------------------------ new request
select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'pickup',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour',
  p_pickup_address => 'Flat 4B, Sai Residency', p_notes => 'call before coming')::text);
select tests.logout();
select results_eq($$select count(*)::int, bool_and(urgent), bool_and(audience = 'shop') from public.notifications
  where order_id = tests.val('o1')::uuid and kind = 'new_request'$$,
  $$values (2, true, true)$$, 'a new request reaches the owner and the staff, urgent');
select is((select params from public.notifications where order_id = tests.val('o1')::uuid and kind = 'new_request' limit 1),
  jsonb_build_object('order_code', (SELECT code from public.orders where id = tests.val('o1')::uuid)),
  'it carries the order code only (no address, notes or phone)');
select is((select count(*)::int from public.notifications where order_id = tests.val('o1')::uuid and user_id = tests.uid('asha')), 0,
  'the customer is not told about their own request');

-- ------------------------------------------------------------ accepted
select tests.login_as('sita');
SELECT public.transition_order(tests.val('o1')::uuid, 'accepted');
select tests.logout();
select results_eq($$select kind, audience, params ->> 'shop_name' from public.notifications
  where order_id = tests.val('o1')::uuid and user_id = tests.uid('asha')$$,
  $$values ('request_accepted'::text, 'customer'::text, 'Olga Laundry'::text)$$, 'accepting tells the customer, with the shop name');

-- ------------------------------------------------------------ cancelled by the customer
select tests.login_as('asha');
SELECT public.transition_order(tests.val('o1')::uuid, 'cancelled_by_customer', 'booked_elsewhere');
select tests.logout();
select is((select count(*)::int from public.notifications where order_id = tests.val('o1')::uuid and kind = 'request_cancelled'), 2,
  'a customer cancel tells the shop');

-- ------------------------------------------------------------ declined
select tests.login_as('asha');
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 1000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour')::text);
select tests.logout();
select tests.login_as('olga');
select throws_like($$select public.transition_order(tests.val('o2')::uuid, 'declined')$$, '%reason%', 'declining needs a reason');
SELECT public.transition_order(tests.val('o2')::uuid, 'declined', 'too_busy');
select tests.logout();
select results_eq($$select kind from public.notifications where order_id = tests.val('o2')::uuid and user_id = tests.uid('asha')$$,
  $$values ('request_declined'::text)$$, 'declining tells the customer');
select is((select status_note from public.orders where id = tests.val('o2')::uuid), 'too_busy', 'the reason is kept for the customer');

-- ------------------------------------------------------------ expired
select tests.login_as('asha');
select tests.remember('o3', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 1000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour')::text);
select tests.logout();
UPDATE public.orders set respond_by = now() - interval '1 minute' where id = tests.val('o3')::uuid;
SELECT private.run_timers();
select is((select status::text from public.orders where id = tests.val('o3')::uuid), 'expired', 'an unanswered request expires');
select is((select kind from public.notifications where order_id = tests.val('o3')::uuid and user_id = tests.uid('asha')), 'request_expired',
  'the customer hears it expired');
select is((select count(*)::int from public.notifications where order_id = tests.val('o3')::uuid and kind = 'request_missed'), 2,
  'the shop hears it missed one');

-- ------------------------------------------------------------ push queue
select tests.login_as('olga');
SELECT public.register_push_token('olga-partner-token-000000001', 'partner', 'android');
SELECT public.register_push_token('olga-customer-token-00000001', 'customer', 'android');
select throws_ok($$select * from public.claim_push_batch()$$, '42501', null, 'apps cannot claim the push queue');
select throws_ok($$select public.report_push('[]')$$, '42501', null, 'or report on it');
select tests.logout();
UPDATE public.profiles set language = 'or' where id = tests.uid('olga');
-- Only this test's notifications are due.
UPDATE public.notifications set push_status = 'skipped' where order_id is distinct from tests.val('o1')::uuid;
-- Due now whatever the time of day (quiet hours move non-urgent ones to 08:00).
UPDATE public.notifications set push_after = now() where order_id = tests.val('o1')::uuid;

set local role service_role;
CREATE temp table claimed as select * from public.claim_push_batch(500);
select is((select count(*)::int from claimed), (select count(*)::int from public.notifications where order_id = tests.val('o1')::uuid),
  'every due notification is claimed once');
select results_eq($$select tokens, language from claimed where kind = 'new_request'
  and id = (select id from public.notifications where kind = 'new_request' and user_id = tests.uid('olga') and order_id = tests.val('o1')::uuid)$$,
  $$values (array['olga-partner-token-000000001'], 'or'::text)$$, 'shop notifications go to the shop app''s tokens, in the person''s language');
select is((select count(*)::int from public.claim_push_batch(500)), 0, 'claimed ones are not handed out twice');

SELECT tests.remember('n_sent', (select id::text from claimed where kind = 'new_request' and tokens <> '{}' limit 1));
SELECT tests.remember('n_fail', (select id::text from claimed where kind = 'request_accepted' limit 1));
select is(public.report_push(jsonb_build_array(
  jsonb_build_object('id', tests.val('n_sent'), 'status', 'sent'),
  jsonb_build_object('id', tests.val('n_fail'), 'status', 'failed', 'error', 'UNAVAILABLE', 'dead_tokens', jsonb_build_array('olga-customer-token-00000001')))),
  2, 'outcomes are recorded');
reset role;
select is((select push_status from public.notifications where id = tests.val('n_sent')::uuid), 'sent', 'sent is kept');
select results_eq($$select push_status, push_after > now() from public.notifications where id = tests.val('n_fail')::uuid$$,
  $$values ('queued'::text, true)$$, 'a failure is retried later');
select is((select count(*)::int from public.push_tokens where token = 'olga-customer-token-00000001'), 0, 'a dead token is forgotten');

UPDATE public.notifications set push_attempts = 3, push_status = 'sending' where id = tests.val('n_fail')::uuid;
set local role service_role;
SELECT public.report_push(jsonb_build_array(jsonb_build_object('id', tests.val('n_fail'), 'status', 'failed')));
reset role;
select is((select push_status from public.notifications where id = tests.val('n_fail')::uuid), 'failed', 'after three tries it stays failed');

select lives_ok($$select private.kick_push()$$, 'the scheduler is harmless without its Vault settings');
select is((select count(*)::int from cron.job where jobname = 'dwaartak-push'), 1, 'the push job runs every minute');

select * from finish();
rollback;
