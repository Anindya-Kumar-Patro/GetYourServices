-- pgTAP: orders — clock, capacity, requests, every flow, quotes, receipts,
-- tokens, reverts, contact rules, visibility.
begin;
create extension if not exists pgtap with schema extensions;

select plan(78);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner EMP-01
select tests.create_user('sita', '+919833333333');   -- staff EMP-02
select tests.create_user('quin', '+919844444444');   -- staff with quotes EMP-03
select tests.create_user('pia', '+919877777777');    -- owner of another shop
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- customer
select tests.create_user('noph');                    -- customer without a verified mobile
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('cats', (SELECT array_agg(id order by id)::text from public.service_categories where slug in ('tailoring', 'laundry', 'fabric')));
select tests.remember('tailoring', (SELECT id::text from public.service_categories where slug = 'tailoring'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));
select tests.remember('fabric', (SELECT id::text from public.service_categories where slug = 'fabric'));
select tests.remember('today', (SELECT (now() at time zone 'Asia/Kolkata')::date::text));
select tests.remember('yymm', (SELECT to_char(now() at time zone 'Asia/Kolkata', 'YYMM')));
select tests.remember('next_no', (SELECT (coalesce((select last_no from private.order_code_counters where city_id = (select id from public.cities where code = 'BBS') and yymm = to_char(now() at time zone 'Asia/Kolkata', 'YYMM')), 0) + 1)::text));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Tailors', tests.val('patia')::int, 'Plot 12, Patia', tests.val('cats')::smallint[])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
select tests.remember('c2', public.create_invite(tests.val('shop')::uuid, '+919844444444', 'staff', p_can_send_quotes => true));
select tests.remember('clock', public.create_shop('Clock Shop', tests.val('patia')::int, 'Lane 1, Patia', array[tests.val('tailoring')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('tailoring')::smallint, (SELECT id from public.garment_types where slug = 'blouse'), 'custom_order', 'from', 45000, 3, 2),
         (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
INSERT into public.catalogue_items (partner_id, category_id, name, price_paise, unit)
  values (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Sambalpuri cotton', 65000, 'metre');
INSERT into public.catalogue_items (partner_id, category_id, name, price_paise, unit, hold_policy, token_paise)
  values (tests.val('shop')::uuid, tests.val('fabric')::smallint, 'Ikat silk saree', 1200000, 'piece', 'token_required', 20000);
update public.partner_private set upi_id = 'olgatailors@okaxis' where partner_id = tests.val('shop')::uuid;
-- Clock shop: Mon-Sat 10:00-13:00 and 15:00-20:00, closed Sunday, holiday Tue 8 Dec 2026.
INSERT into public.partner_hours (partner_id, weekday, opens, closes)
  select tests.val('clock')::uuid, d, t.o, t.c from generate_series(1, 6) d, (values ('10:00'::time, '13:00'::time), ('15:00', '20:00')) t(o, c);
INSERT into public.partner_holidays (partner_id, from_date, to_date, note) values (tests.val('clock')::uuid, '2026-12-08', '2026-12-08', 'Puja');
select tests.logout();
select tests.login_as('sita');
select tests.remember('j1', public.accept_invite(tests.val('c1'))::text);
select tests.logout();
select tests.login_as('quin');
select tests.remember('j2', public.accept_invite(tests.val('c2'))::text);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('blouse', (SELECT id::text from public.services where pricing_mode = 'from' and partner_id = tests.val('shop')::uuid));
select tests.remember('wash', (SELECT id::text from public.services where pricing_mode = 'per_kg' and partner_id = tests.val('shop')::uuid));
select tests.remember('cotton', (SELECT id::text from public.catalogue_items where unit = 'metre' and partner_id = tests.val('shop')::uuid));
select tests.remember('silk', (SELECT id::text from public.catalogue_items where unit = 'piece' and partner_id = tests.val('shop')::uuid));

-- ------------------------------------------------------------ opening-hours clock
select is(private.add_open_minutes(tests.val('clock')::uuid, '2026-12-07 21:00+05:30', 60), '2026-12-09 11:00+05:30'::timestamptz,
  'Monday 21:00 + 1 h skips the night and Tuesday''s holiday: Wednesday 11:00');
select is(private.add_open_minutes(tests.val('clock')::uuid, '2026-12-09 12:30+05:30', 60), '2026-12-09 15:30+05:30'::timestamptz,
  'the lunch break does not count');
select is(private.add_open_minutes(tests.val('clock')::uuid, '2026-12-12 19:30+05:30', 60), '2026-12-14 10:30+05:30'::timestamptz,
  'Saturday 19:30 + 1 h: 30 min Saturday, closed Sunday, 30 min Monday');
select is(private.add_open_minutes(tests.val('clock')::uuid, '2026-12-09 08:00+05:30', 60), '2026-12-09 11:00+05:30'::timestamptz,
  'before opening, the clock starts at opening time');
select is(private.add_open_minutes(tests.val('shop')::uuid, '2026-12-07 21:00+05:30', 60), '2026-12-07 22:00+05:30'::timestamptz,
  'a shop without hours uses the plain clock');

-- ------------------------------------------------------------ capacity and ready dates
select tests.as_anon();
select is(public.earliest_ready_date(tests.val('blouse')::uuid), tests.val('today')::date + 3, 'anon previews the earliest ready date: today + 3 days');
select tests.logout();

select tests.login_as('noph');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))))$$,
  '%verify your mobile%', 'a customer needs a verified mobile to order');
select tests.logout();

select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'), 'qty', 2)), p_notes => 'Boat neck')::text);
select results_eq($$select code, status::text, promised_ready_date, amount_estimated_paise, commission_rate_bps from public.orders where id = tests.val('o1')::uuid$$,
  $$values ('BBS-' || tests.val('yymm') || '-' || lpad(tests.val('next_no'), 4, '0'), 'requested', tests.val('today')::date + 3, 90000::bigint, 0)$$,
  'a request gets a BBS code, the earliest date and the estimate (no commission: shops pay ₹99 a month)');
select ok((select respond_by between now() + interval '59 minutes' and now() + interval '61 minutes' from public.orders where id = tests.val('o1')::uuid),
  'the shop has 1 hour to answer');
select is((select count(*)::int from public.order_events where order_id = tests.val('o1')::uuid and kind = 'created'), 1, 'the history starts with "created"');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse')),
  jsonb_build_object('service_id', tests.val('wash'))))$$, '%one kind of service%', 'one request is one kind of service');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))), p_mode => 'home_visit')$$,
  '%home visits%', 'home visits only where the shop offers them');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))), p_express => true)$$,
  '%express%', 'express only where offered');
select throws_ok($$update public.orders set status = 'completed' where id = tests.val('o1')::uuid$$, '42501', null,
  'customers cannot change an order directly');
select tests.logout();

select tests.login_as('bina');
select is(public.earliest_ready_date(tests.val('blouse')::uuid), tests.val('today')::date + 4, 'two blouses fill day 3, so the earliest is day 4');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid, jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))),
  p_ready_date => tests.val('today')::date + 3)$$, '%earliest ready date%', 'a customer cannot pick a full day');
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('blouse'))), p_ready_date => tests.val('today')::date + 6)::text);
select is((select promised_ready_date from public.orders where id = tests.val('o2')::uuid), tests.val('today')::date + 6, 'a later date is fine');
select is((select code from public.orders where id = tests.val('o2')::uuid), 'BBS-' || tests.val('yymm') || '-' || lpad((tests.val('next_no')::int + 1)::text, 4, '0'), 'codes count up');
select is((select count(*)::int from public.orders), 1, 'a customer sees only their own orders');
select tests.logout();

select tests.login_as('olga');
INSERT into public.capacity_overrides (partner_id, day, service_id, capacity) values (tests.val('shop')::uuid, tests.val('today')::date + 4, tests.val('blouse')::uuid, 0);
select is(public.earliest_ready_date(tests.val('blouse')::uuid), tests.val('today')::date + 5, 'a closed day is skipped');
select tests.logout();

-- ------------------------------------------------------------ who sees what
select tests.login_as('sita');
select is((select count(*)::int from public.orders), 2, 'shop staff see the shop''s orders');
select is((select customer_name from public.orders where id = tests.val('o1')::uuid), 'Customer', 'the shop sees a name snapshot, not the profile');
select tests.logout();
select tests.login_as('pia');
select is((select count(*)::int from public.orders), 0, 'another shop sees none');
select tests.logout();

-- ------------------------------------------------------------ Flow A: custom order
select tests.login_as('asha');
select throws_like($$select public.transition_order(tests.val('o1')::uuid, 'accepted')$$, '%cannot move%', 'a customer cannot accept their own request');
select tests.logout();

select tests.login_as('sita');
select lives_ok($$select public.transition_order(tests.val('o1')::uuid, 'accepted')$$, 'staff accepts the request');
select results_eq($$select actor_role, employee_code from public.order_events where order_id = tests.val('o1')::uuid and to_status = 'accepted'$$,
  $$values ('shop', 'EMP-02')$$, 'the history shows who accepted it');
select is((select respond_by from public.orders where id = tests.val('o1')::uuid), null, 'the reply clock stops');
select throws_ok($$select public.send_quote(tests.val('o1')::uuid, '[{"label": "Blouse", "paise": 50000}]', 100000, tests.val('today')::date + 4)$$,
  '42501', null, 'staff without the quotes toggle cannot quote');
select throws_like($$select public.transition_order(tests.val('o2')::uuid, 'declined')$$, '%reason%', 'declining needs a reason');
select lives_ok($$select public.transition_order(tests.val('o2')::uuid, 'declined', 'Fully booked for weddings')$$, 'staff declines with a reason');
select tests.logout();

select tests.login_as('quin');
select tests.remember('q1', public.send_quote(tests.val('o1')::uuid, '[{"label": "Blouse x2", "paise": 100000}]', 100000, tests.val('today')::date + 5)::text);
select ok((select valid_until between now() + interval '23 hours 59 minutes' and now() + interval '24 hours 1 minute' from public.quotes where id = tests.val('q1')::uuid),
  'a quote is valid for 24 hours');
select tests.remember('q2', public.send_quote(tests.val('o1')::uuid, '[{"label": "Blouse x2", "paise": 95000}]', 95000, tests.val('today')::date + 5)::text);
select results_eq($$select version, status::text from public.quotes where order_id = tests.val('o1')::uuid order by version$$,
  $$values (1, 'superseded'), (2, 'sent')$$, 'a new quote supersedes the old one');
select tests.logout();

select tests.login_as('asha');
select throws_like($$select public.answer_quote(tests.val('q1')::uuid, 'accept')$$, '%no longer open%', 'an old quote cannot be accepted');
select throws_like($$select public.answer_quote(tests.val('q2')::uuid, 'change')$$, '%what should change%', 'asking for changes needs a note');
select lives_ok($$select public.answer_quote(tests.val('q2')::uuid, 'change', 'Add piping on the sleeves')$$, 'the customer asks for a change');
select tests.logout();
select tests.login_as('quin');
select tests.remember('q3', public.send_quote(tests.val('o1')::uuid, '[{"label": "Blouse x2 with piping", "paise": 105000}]', 105000, tests.val('today')::date + 6, 20000)::text);
select tests.logout();
select tests.login_as('bina');
select throws_ok($$select public.answer_quote(tests.val('q3')::uuid, 'accept')$$, '42501', null, 'only the order''s customer answers its quote');
select tests.logout();
select tests.login_as('asha');
select lives_ok($$select public.answer_quote(tests.val('q3')::uuid, 'accept')$$, 'the customer accepts');
select results_eq($$select status::text, amount_estimated_paise, promised_ready_date, accepted_quote_id from public.orders where id = tests.val('o1')::uuid$$,
  $$values ('confirmed', 105000::bigint, tests.val('today')::date + 6, tests.val('q3')::uuid)$$, 'the order takes the quote''s price and date');
select tests.logout();

select tests.login_as('sita');
SELECT public.transition_order(tests.val('o1')::uuid, 'in_progress');
SELECT public.transition_order(tests.val('o1')::uuid, 'trial_ready');
select throws_like($$select public.transition_order(tests.val('o1')::uuid, 'delivered')$$, '%cannot move%', 'trial-ready cannot jump to delivered');
SELECT public.transition_order(tests.val('o1')::uuid, 'ready');
select lives_ok($$select public.deliver_order(tests.val('o1')::uuid, 105000, 'upi')$$, 'staff hands over and records payment');
select tests.logout();
select tests.login_as('asha');
select lives_ok($$select public.transition_order(tests.val('o1')::uuid, 'completed')$$, 'the customer confirms completion');
select ok((select completed_at is not null and paid_at is not null and payment_mode = 'upi' from public.orders where id = tests.val('o1')::uuid),
  'completion and payment are recorded');
select is((select count(*)::int from public.order_events where order_id = tests.val('o1')::uuid), 12, 'every step is in the history');
select tests.logout();

-- ------------------------------------------------------------ Flow B: quick job, 15 % rule, revert, date revision
select tests.login_as('asha');
select tests.remember('o3', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 3000)), p_mode => 'dropoff')::text);
select is((select amount_estimated_paise from public.orders where id = tests.val('o3')::uuid), 24000::bigint, '3 kg at Rs 80/kg is estimated at Rs 240');
select tests.remember('o4', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 3000)))::text);
select tests.logout();

select tests.login_as('sita');
SELECT public.transition_order(tests.val('o3')::uuid, 'accepted');
SELECT public.transition_order(tests.val('o4')::uuid, 'accepted');
select is(public.record_receipt(tests.val('o3')::uuid, 27000), 'received', 'up to 15 % over the estimate needs no approval');
select throws_like($$select public.record_receipt(tests.val('o4')::uuid, 40000)$$, '%explain why%', 'more than 15 % over needs a reason');
select is(public.record_receipt(tests.val('o4')::uuid, 40000, 'Heavy bedsheets, 5 kg'), 'approval_needed', 'and the customer''s approval');
select is((select status::text from public.orders where id = tests.val('o4')::uuid), 'accepted', 'the order waits');
select throws_ok($$select public.approve_final_amount(tests.val('o4')::uuid)$$, '42501', null, 'the shop cannot approve for the customer');
select tests.logout();
select tests.login_as('asha');
select lives_ok($$select public.approve_final_amount(tests.val('o4')::uuid)$$, 'the customer approves');
select is((select status::text from public.orders where id = tests.val('o4')::uuid), 'received', 'then it is received');
select tests.logout();

select tests.login_as('sita');
SELECT public.transition_order(tests.val('o3')::uuid, 'ready');
select throws_ok($$select public.revert_last_status(tests.val('o3')::uuid, 'oops')$$, '42501', null, 'staff cannot undo');
select throws_like($$select public.revise_ready_date(tests.val('o4')::uuid, tests.val('today')::date + 3, '')$$, '%reason%', 'moving the date needs a reason');
select lives_ok($$select public.revise_ready_date(tests.val('o4')::uuid, tests.val('today')::date + 3, 'Machine repair')$$, 'staff moves the ready date');
select throws_ok($$select public.get_customer_phone(tests.val('o3')::uuid)$$, '42501', null, 'staff without the toggle cannot see the phone');
select tests.logout();

select tests.login_as('olga');
select lives_ok($$select public.revert_last_status(tests.val('o3')::uuid, 'Marked ready by mistake')$$, 'the owner undoes a staff change');
select is((select status::text from public.orders where id = tests.val('o3')::uuid), 'received', 'back to the previous status');
select throws_like($$select public.revert_last_status(tests.val('o3')::uuid, 'again')$$, '%recent staff%', 'only the latest staff change, once');
select results_eq($$select revision_count, revised_ready_date from public.orders where id = tests.val('o4')::uuid$$,
  $$values (1::smallint, tests.val('today')::date + 3)$$, 'the revision is counted');
select is(public.get_customer_phone(tests.val('o3')::uuid), '+919800000001', 'the owner sees the customer''s phone on an open order');
select tests.logout();

-- ------------------------------------------------------------ Flow C: holds and tokens
select tests.login_as('asha');
select throws_like($$select public.create_catalogue_hold(tests.val('cotton')::uuid, 2.5, null, null)$$, '%choose when you will come%', 'a hold needs a visit slot');
select tests.remember('o5', public.create_catalogue_hold(tests.val('cotton')::uuid, 2.5, now() + interval '1 day', now() + interval '1 day 1 hour')::text);
select results_eq($$select status::text, amount_estimated_paise, token_paise from public.orders where id = tests.val('o5')::uuid$$,
  $$values ('hold_requested', 162500::bigint, null::bigint)$$, 'a no-payment hold waits for the shop (2.5 m x Rs 650)');
select tests.remember('o6', public.create_catalogue_hold(tests.val('silk')::uuid, 1, now() + interval '2 days', now() + interval '2 days 2 hours')::text);
select results_eq($$select status::text, token_paise from public.orders where id = tests.val('o6')::uuid$$,
  $$values ('awaiting_token', 20000::bigint)$$, 'a token item waits for the token');
select ok((select hold_expires_at between now() + interval '29 minutes' and now() + interval '31 minutes' from public.orders where id = tests.val('o6')::uuid),
  'the token is due within 30 minutes');
select is(public.get_token_payment(tests.val('o6')::uuid) ->> 'upi_id', 'olgatailors@okaxis', 'the customer gets the shop''s UPI id to pay');
select throws_like($$select public.get_token_payment(tests.val('o5')::uuid)$$, '%no token%', 'no UPI id when no token is due');
select tests.logout();

select tests.login_as('bina');
select throws_like($$select public.get_token_payment(tests.val('o6')::uuid)$$, '%no token%', 'nobody else gets it');
select tests.logout();

select tests.login_as('sita');
select lives_ok($$select public.transition_order(tests.val('o5')::uuid, 'reserved')$$, 'the shop confirms the no-payment hold');
select ok((select hold_expires_at = slot_end from public.orders where id = tests.val('o5')::uuid), 'it is held until the end of the visit slot');
select lives_ok($$select public.mark_token_received(tests.val('o6')::uuid)$$, 'the shop marks the token received');
select ok((select status = 'reserved' and token_received_at is not null from public.orders where id = tests.val('o6')::uuid), 'which reserves the item');
select lives_ok($$select public.transition_order(tests.val('o5')::uuid, 'collected')$$, 'the customer collects it');
select tests.logout();

-- ------------------------------------------------------------ system moves
select tests.login_as('bina');
select tests.remember('o7', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 1000)))::text);
select throws_like($$select public.transition_order(tests.val('o7')::uuid, 'expired')$$, '%cannot move%', 'a customer cannot expire a request');
select throws_like($$select public.transition_order(tests.val('o7')::uuid, 'cancelled_by_customer')$$, '%reason%', 'cancelling needs a reason');
select tests.logout();
select lives_ok($$select public.transition_order(tests.val('o7')::uuid, 'expired')$$, 'the system (no user) expires an unanswered request');
select is((select actor_role from public.order_events where order_id = tests.val('o7')::uuid order by id desc limit 1), 'system', 'recorded as system');

select tests.as_anon();
select throws_ok($$select * from public.orders$$, '42501', null, 'anon cannot read orders');
select throws_ok($$select public.transition_order(tests.val('o7')::uuid, 'accepted')$$, '42501', null, 'anon cannot call order functions');
select tests.logout();

select * from finish();
rollback;
