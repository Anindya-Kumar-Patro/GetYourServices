-- pgTAP: timer job and nightly shop metrics.
begin;
create extension if not exists pgtap with schema extensions;

select plan(10);

-- Dev also holds sample and real orders; set them aside so the timer counts
-- below only see this test's orders (everything rolls back at the end).
DELETE FROM public.orders;

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('cats', (SELECT array_agg(id order by id)::text from public.service_categories where slug in ('tailoring', 'laundry', 'fabric')));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));
select tests.remember('fabric', (SELECT id::text from public.service_categories where slug = 'fabric'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Tailors', tests.val('patia')::int, 'Plot 12, Patia', tests.val('cats')::smallint[])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, (SELECT id from public.garment_types where slug = 'blouse'), 'custom_order', 'fixed', 45000, 3, 50),
         (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 50);
INSERT into public.catalogue_items (partner_id, category_id, name, price_paise, unit, hold_policy, token_paise)
  values (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Cotton', 65000, 'metre', null, null),
         (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Silk', 900000, 'piece', 'token_required', 20000);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('blouse', (SELECT id::text from public.services where flow_type = 'custom_order' and partner_id = tests.val('shop')::uuid));
select tests.remember('wash', (SELECT id::text from public.services where flow_type = 'quick_job' and partner_id = tests.val('shop')::uuid));

-- Seven orders, each set up to hit one timer.
select tests.login_as('asha');
select tests.remember('req', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))))::text);
select tests.remember('quote', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))))::text);
select tests.remember('noshow', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))),
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.remember('deliv', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('hold', public.create_catalogue_hold((SELECT id from public.catalogue_items where name = 'Cotton'), 1, now() + interval '1 day', now() + interval '1 day 1 hour')::text);
select tests.remember('token', public.create_catalogue_hold((SELECT id from public.catalogue_items where name = 'Silk'), 1, now() + interval '1 day', now() + interval '1 day 1 hour')::text);
select tests.remember('fresh', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))))::text);
select tests.logout();

select tests.login_as('olga');
SELECT public.transition_order(tests.val('quote')::uuid, 'accepted');
SELECT public.send_quote(tests.val('quote')::uuid, '[{"label": "Blouse", "paise": 45000}]', 45000, current_date + 5);
SELECT public.transition_order(tests.val('noshow')::uuid, 'accepted');
SELECT public.transition_order(tests.val('deliv')::uuid, 'accepted');
SELECT public.record_receipt(tests.val('deliv')::uuid, 8000);
SELECT public.transition_order(tests.val('deliv')::uuid, 'ready');
SELECT public.deliver_order(tests.val('deliv')::uuid, 8000, 'cash');
select tests.logout();

-- Push the deadlines into the past (as the test owner).
UPDATE public.orders set respond_by = now() - interval '1 minute' where id in (tests.val('req')::uuid, tests.val('hold')::uuid);
UPDATE public.quotes set valid_until = now() - interval '1 minute' where order_id = tests.val('quote')::uuid;
UPDATE public.orders set slot_start = now() - interval '26 hours', slot_end = now() - interval '25 hours' where id = tests.val('noshow')::uuid;
UPDATE public.orders set delivered_at = now() - interval '73 hours' where id = tests.val('deliv')::uuid;
UPDATE public.orders set hold_expires_at = now() - interval '1 minute' where id = tests.val('token')::uuid;

-- ------------------------------------------------------------ timers
select is(private.run_timers(), '{"requests_expired": 1, "holds_expired": 1, "quotes_expired": 1, "tokens_expired": 1,
  "reservations_expired": 0, "completed": 1, "no_show": 1, "accounts_deleted": 0,
  "reminders": 0, "appointments_no_show": 0, "appointments_completed": 0}'::jsonb, 'one of each timer fires');
select results_eq($$select status::text from public.orders where id in (tests.val('req')::uuid, tests.val('quote')::uuid, tests.val('noshow')::uuid,
  tests.val('deliv')::uuid, tests.val('hold')::uuid, tests.val('token')::uuid, tests.val('fresh')::uuid) order by code$$,
  $$values ('expired'), ('quote_expired'), ('no_show'), ('completed'), ('reservation_expired'), ('reservation_expired'), ('requested')$$,
  'each order lands in the right status; a fresh request is untouched');
select is((select status::text from public.quotes where order_id = tests.val('quote')::uuid), 'expired', 'the quote is marked expired');
select is((select count(*)::int from public.order_events where actor_role = 'system'), 6, 'each move is recorded as the system');
select is(private.run_timers() ->> 'requests_expired', '0', 'running again changes nothing');

-- ------------------------------------------------------------ metrics
-- Five requests answered (2 within the hour), one expired, one withdrawn.
select tests.login_as('asha');
select tests.remember('m1', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('m2', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('m3', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('m4', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('m5', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
select tests.remember('m6', public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'))))::text);
SELECT public.transition_order(tests.val('m6')::uuid, 'cancelled_by_customer', 'Changed my mind');
select tests.logout();
select tests.login_as('olga');
SELECT public.transition_order(tests.val(x)::uuid, 'accepted') from unnest(array['m1', 'm2', 'm3', 'm4', 'm5']) x;
select tests.logout();
UPDATE public.order_events set created_at = created_at + interval '20 minutes'
  where to_status = 'accepted' and order_id in (tests.val('m1')::uuid, tests.val('m2')::uuid, tests.val('m3')::uuid);

select is(private.refresh_partner_metrics() >= 1, true, 'metrics refresh runs');
-- Requests counted: req (expired), quote, noshow, deliv, hold (expired), token is not a request,
-- m1-m5; left out: fresh (still waiting) and m6 (withdrawn before an answer).
select results_eq($$select reply_rate_pct, reply_p50_minutes from public.partners where id = tests.val('shop')::uuid$$,
  $$values (80::smallint, 0)$$,
  'reply rate = 8 answered of 10 (waiting and withdrawn left out); typical reply time is the median');
select is((select on_time_pct from public.partners where id = tests.val('shop')::uuid), null, 'on-time % stays hidden under 5 deliveries');

select ok(exists (select 1 from cron.job where jobname = 'dwaartak-timers' and schedule = '*/5 * * * *'), 'the timer job runs every 5 minutes');
select ok(exists (select 1 from cron.job where jobname = 'dwaartak-metrics' and schedule = '0 21 * * *'), 'metrics refresh nightly at 02:30 IST');

select * from finish();
rollback;
