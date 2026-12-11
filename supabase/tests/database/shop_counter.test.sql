-- pgTAP: Section 5 step 5 — receiving items line by line, the final amount
-- and the customer's approval above 15 %, ready-date changes reaching the
-- customer, in progress / ready, and the owner's undo.
begin;
create extension if not exists pgtap with schema extensions;

select plan(20);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- another customer
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10),
         (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'iron_only'), 'quick_job', 'per_piece', 1000, 1, 50),
         (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_iron'), 'quick_job', 'quote_only', null, 1, 10);
select tests.logout();
select tests.login_as('sita');
SELECT public.accept_invite(tests.val('c1'));
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT s.id::text from public.services s join public.garment_types g on g.id = s.garment_type_id where s.partner_id = tests.val('shop')::uuid and g.slug = 'wash_fold'));
select tests.remember('iron', (SELECT s.id::text from public.services s join public.garment_types g on g.id = s.garment_type_id where s.partner_id = tests.val('shop')::uuid and g.slug = 'iron_only'));
select tests.remember('quote', (SELECT s.id::text from public.services s join public.garment_types g on g.id = s.garment_type_id where s.partner_id = tests.val('shop')::uuid and g.slug = 'wash_iron'));

-- Order 1: 2 kg wash (estimate Rs 160) + 4 shirts to iron (Rs 40) = Rs 200.
select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000),
                    jsonb_build_object('service_id', tests.val('iron'), 'qty', 4)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.logout();
select tests.remember('l_wash', (SELECT id::text from public.order_items where order_id = tests.val('o1')::uuid and pricing_mode = 'per_kg'));
select tests.remember('l_iron', (SELECT id::text from public.order_items where order_id = tests.val('o1')::uuid and pricing_mode = 'per_piece'));

select tests.login_as('sita');
select throws_like($$select public.receive_items(tests.val('o1')::uuid, '[]')$$, '%accepted quick job%', 'nothing can be received before accepting');
SELECT public.transition_order(tests.val('o1')::uuid, 'accepted');
select throws_like($$select public.receive_items(tests.val('o1')::uuid,
  jsonb_build_array(jsonb_build_object('id', tests.val('l_iron'), 'unit_price_paise', 500)))$$, '%fixed price%',
  'a fixed price cannot be changed at the counter');
-- Weighed 2.2 kg (Rs 176) + 4 shirts (Rs 40) = Rs 216: 8 % over, no approval.
select is(public.receive_items(tests.val('o1')::uuid, jsonb_build_array(
    jsonb_build_object('id', tests.val('l_wash'), 'weight_g', 2200, 'tag_no', ' A12 '),
    jsonb_build_object('id', tests.val('l_iron'), 'qty', 4, 'tag_no', 'A13'))), 'received',
  'up to 15 % over the estimate: received straight away');
select results_eq($$select status::text, amount_final_paise from public.orders where id = tests.val('o1')::uuid$$,
  $$values ('received'::text, 21600::bigint)$$, 'the final amount comes from the weighed and counted lines');
select is((select tag_no from public.order_items where id = tests.val('l_wash')::uuid), 'A12', 'tag numbers are kept, trimmed');
select tests.logout();
select is((select count(*)::int from public.notifications where order_id = tests.val('o1')::uuid and kind = 'items_received'), 1,
  'the customer hears the shop has the items');

-- In progress, ready; the owner undoes the staff member's "ready".
select tests.login_as('sita');
SELECT public.transition_order(tests.val('o1')::uuid, 'in_progress');
SELECT public.transition_order(tests.val('o1')::uuid, 'ready');
select throws_ok($$select public.revert_last_status(tests.val('o1')::uuid, 'pressed by mistake')$$, '42501', null,
  'staff cannot undo');
select tests.logout();
select is((select count(*)::int from public.notifications where order_id = tests.val('o1')::uuid and kind = 'order_ready'), 1,
  'ready reaches the customer');
select tests.login_as('olga');
select lives_ok($$select public.revert_last_status(tests.val('o1')::uuid, 'not ironed yet')$$, 'the owner undoes it within 30 minutes');
select is((select status::text from public.orders where id = tests.val('o1')::uuid), 'in_progress', 'back to in progress');
select tests.logout();

-- ------------------------------------------------------------ approval above 15 %
select tests.login_as('asha');
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.logout();
select tests.remember('l2', (SELECT id::text from public.order_items where order_id = tests.val('o2')::uuid));
select tests.login_as('sita');
SELECT public.transition_order(tests.val('o2')::uuid, 'accepted');
select throws_like($$select public.receive_items(tests.val('o2')::uuid,
  jsonb_build_array(jsonb_build_object('id', tests.val('l2'), 'weight_g', 3000)))$$, '%explain why%',
  'more than 15 % over needs a reason');
select is(public.receive_items(tests.val('o2')::uuid,
  jsonb_build_array(jsonb_build_object('id', tests.val('l2'), 'weight_g', 3000)), 'Two heavy blankets inside'),
  'approval_needed', '3 kg instead of 2: the customer approves first');
select tests.logout();
select results_eq($$select status::text, amount_final_paise, final_amount_note from public.orders where id = tests.val('o2')::uuid$$,
  $$values ('accepted'::text, 24000::bigint, 'Two heavy blankets inside'::text)$$, 'the order waits with the amount and the reason');
select is((select params ->> 'amount_paise' from public.notifications where order_id = tests.val('o2')::uuid and kind = 'approve_amount'),
  '24000', 'the customer is asked to approve Rs 240');
select tests.login_as('bina');
select throws_ok($$select public.approve_final_amount(tests.val('o2')::uuid)$$, '42501', null, 'only the customer approves');
select tests.logout();
select tests.login_as('asha');
SELECT public.approve_final_amount(tests.val('o2')::uuid);
select tests.logout();
select is((select status::text from public.orders where id = tests.val('o2')::uuid), 'received', 'approved: received');
select results_eq($$select kind from public.notifications where order_id = tests.val('o2')::uuid and kind in ('amount_approved', 'items_received') order by kind$$,
  $$values ('amount_approved'::text), ('amount_approved'::text)$$,
  'the shop hears it was approved; the customer isn''t told about their own approval');

-- ------------------------------------------------------------ priced at the shop
select tests.login_as('asha');
select tests.remember('o3', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('quote'), 'qty', 2)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.logout();
select tests.remember('l3', (SELECT id::text from public.order_items where order_id = tests.val('o3')::uuid));
select tests.login_as('olga');
SELECT public.transition_order(tests.val('o3')::uuid, 'accepted');
select throws_like($$select public.receive_items(tests.val('o3')::uuid, '[]')$$, '%price for every item%',
  'an item priced at the shop needs its price');
select is(public.receive_items(tests.val('o3')::uuid,
  jsonb_build_array(jsonb_build_object('id', tests.val('l3'), 'unit_price_paise', 15000))), 'received',
  'with no estimate there is nothing to approve: 2 x Rs 150 received');

-- ------------------------------------------------------------ ready date
SELECT public.revise_ready_date(tests.val('o3')::uuid, (now() at time zone 'Asia/Kolkata')::date + 5, 'Dryer is being repaired');
select tests.logout();
select is((select params ->> 'date' from public.notifications where order_id = tests.val('o3')::uuid and kind = 'ready_date_revised'),
  to_char((now() at time zone 'Asia/Kolkata')::date + 5, 'YYYY-MM-DD'), 'the customer hears the new ready date');

select * from finish();
rollback;
