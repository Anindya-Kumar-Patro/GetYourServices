-- pgTAP: Section 5 step 7 — "What to pay" is the same for both sides; the
-- UPI ID shows once the shop has the items; the shop hands over with the
-- amount and cash / UPI; the customer confirms (commission recorded) or
-- reports a problem (order on hold, no commission).
begin;
create extension if not exists pgtap with schema extensions;

select plan(14);

select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
SELECT public.set_app_discount(tests.val('shop')::uuid, 10);
UPDATE public.partner_private set upi_id = 'olgalaundry@okaxis' where partner_id = tests.val('shop')::uuid;
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

-- Two orders of 2 kg (Rs 160 - 16 = Rs 144).
select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select is(public.get_order_bill(tests.val('o1')::uuid) ->> 'upi_id', null, 'no UPI ID before the shop has the items');
select tests.logout();

select tests.login_as('olga');
DO $$
declare o text;
begin
  foreach o in array array[tests.val('o1'), tests.val('o2')] loop
    perform public.transition_order(o::uuid, 'accepted');
    perform public.receive_items(o::uuid, '[]');
    perform public.transition_order(o::uuid, 'ready');
  end loop;
end $$;
select is(public.get_order_bill(tests.val('o1')::uuid) ->> 'total_paise', '14400', 'the shop sees Rs 144 to collect');
select tests.logout();

select tests.login_as('asha');
select results_eq($$select b ->> 'total_paise', b ->> 'upi_id', b ->> 'payee_name' from (select public.get_order_bill(tests.val('o1')::uuid) b) x$$,
  $$values ('14400'::text, 'olgalaundry@okaxis'::text, 'Olga Laundry'::text)$$,
  'the customer sees the same Rs 144, the shop''s UPI ID and name');
select throws_ok($$select public.deliver_order(tests.val('o1')::uuid, 14400, 'upi')$$, '42501', null, 'only the shop hands over');
select tests.logout();

-- ------------------------------------------------------------ hand over
select tests.login_as('olga');
select throws_ok($$select public.deliver_order(tests.val('o1')::uuid, 14400, 'card')$$, '23514', null, 'paid by cash, UPI or other');
SELECT public.deliver_order(tests.val('o1')::uuid, 14400, 'upi');
SELECT public.deliver_order(tests.val('o2')::uuid, 14400, 'cash');
select tests.logout();
select results_eq($$select status::text, amount_paid_paise, payment_mode from public.orders where id = tests.val('o1')::uuid$$,
  $$values ('delivered'::text, 14400::bigint, 'upi'::text)$$, 'handed over: Rs 144 by UPI');
select is((select count(*)::int from public.commission_entries where order_id = tests.val('o1')::uuid), 0, 'no commission until completed');

-- ------------------------------------------------------------ customer confirms
select tests.login_as('asha');
select is(public.get_order_bill(tests.val('o1')::uuid) ->> 'upi_id', 'olgalaundry@okaxis', 'the UPI ID is still there after collection (pay later)');
SELECT public.transition_order(tests.val('o1')::uuid, 'completed');
select is((select status::text from public.orders where id = tests.val('o1')::uuid), 'completed', 'the customer confirms');
select is(public.get_order_bill(tests.val('o1')::uuid) ->> 'upi_id', null, 'and the UPI ID is no longer shown');
select tests.logout();
select is((select count(*)::int from public.commission_entries where order_id = tests.val('o1')::uuid), 0,
  'completed, and no commission recorded (₹99 a month instead)');

-- ------------------------------------------------------------ something's wrong
select tests.login_as('asha');
SELECT public.raise_order_issue(tests.val('o2')::uuid, 'lost_item', 'One saree missing');
select results_eq($$select status::text, status_note from public.orders where id = tests.val('o2')::uuid$$,
  $$values ('disputed'::text, 'lost_item'::text)$$, 'a problem after collection puts the order on hold');
select tests.logout();
UPDATE public.orders set delivered_at = now() - interval '4 days' where id = tests.val('o2')::uuid;
SELECT private.run_timers();
select is((select status::text from public.orders where id = tests.val('o2')::uuid), 'disputed', 'it doesn''t complete by itself');
select is((select count(*)::int from public.commission_entries where order_id = tests.val('o2')::uuid), 0, 'and no commission is recorded');

select * from finish();
rollback;
