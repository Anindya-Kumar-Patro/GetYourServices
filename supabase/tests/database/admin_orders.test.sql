-- pgTAP: Section 5 step 8 — admin orders, problem reports (resolving a
-- disputed order completes it), reported chats, discount, commission and
-- the dashboard counts. Super admin with MFA only; changes are audited.
begin;
create extension if not exists pgtap with schema extensions;

select plan(18);

select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

-- An order collected, then disputed.
select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.logout();
select tests.login_as('olga');
SELECT public.transition_order(tests.val('o1')::uuid, 'accepted');
SELECT public.receive_items(tests.val('o1')::uuid, '[]');
SELECT public.transition_order(tests.val('o1')::uuid, 'ready');
SELECT public.deliver_order(tests.val('o1')::uuid, 16000, 'cash');
select tests.logout();
select tests.login_as('asha');
SELECT public.raise_order_issue(tests.val('o1')::uuid, 'lost_item', 'One saree missing');
select tests.remember('t1', public.open_order_chat(tests.val('o1')::uuid)::text);
select tests.logout();
select tests.login_as('olga');
select tests.remember('m1', public.send_chat_message(tests.val('t1')::uuid, 'Stop wasting my time')::text);
select tests.logout();
select tests.login_as('asha');
SELECT public.report_chat_message(tests.val('m1')::uuid, 'abusive');
select tests.logout();

-- ------------------------------------------------------------ access
select tests.login_as('olga');
select throws_ok($$select * from public.admin_orders()$$, '42501', null, 'shops cannot use the admin order search');
select tests.logout();
select tests.login_as('boss');
select throws_ok($$select * from public.admin_orders()$$, '42501', null, 'admins need MFA');
select tests.logout();

select tests.login_as('boss', 'aal2');
-- ------------------------------------------------------------ dashboard + search
select results_eq($$select orders_today, orders_active, issues_open, chat_reports_open from public.admin_dashboard()$$,
  $$select (select count(*)::int from public.orders where (created_at at time zone 'Asia/Kolkata')::date = (now() at time zone 'Asia/Kolkata')::date),
           (select count(*)::int from public.orders where status in ('requested', 'accepted', 'received', 'in_progress', 'ready', 'delivered', 'disputed')),
           (select count(*)::int from public.order_issues where status <> 'resolved'),
           (select count(*)::int from public.chat_reports where status = 'open')$$,
  'the dashboard counts today''s orders, active ones, open reports and reported chats');
select is((select count(*)::int from public.admin_orders((SELECT code from public.orders where id = tests.val('o1')::uuid))), 1, 'search by order code');
select is((select count(*)::int from public.admin_orders('9800000001')), 1, 'search by the customer''s mobile');
select ok(tests.val('o1')::uuid in (select order_id from public.admin_orders(null, 'problem', 500)), 'the problem filter finds the disputed order');
select ok(tests.val('o1')::uuid not in (select order_id from public.admin_orders(null, 'done', 500)), 'and it isn''t done');
select is((select count(*)::int from public.order_events where order_id = tests.val('o1')::uuid), 6, 'admins read the order''s history');

-- ------------------------------------------------------------ problem report
select tests.remember('i1', (SELECT issue_id::text from public.admin_issues() limit 1));
select throws_like($$select public.admin_update_issue(tests.val('i1')::uuid, 'resolved', '')$$, '%reason%', 'an answer is required');
select lives_ok($$select public.admin_update_issue(tests.val('i1')::uuid, 'resolved', 'Shop found the saree; returned on 16 Dec')$$,
  'Dwaartak resolves the report');
select is((select status::text from public.orders where id = tests.val('o1')::uuid), 'completed', 'which completes the order on hold');
select is((select base_paise from public.commission_entries where order_id = tests.val('o1')::uuid), 16000::bigint,
  'and records the commission on Rs 160 (this shop gives no discount)');

-- ------------------------------------------------------------ reported chat
select is((select message_body from public.admin_chat_reports() limit 1), 'Stop wasting my time', 'the reported message is shown');
select is((select count(*)::int from public.chat_messages where thread_id = tests.val('t1')::uuid), 1, 'with the chat it belongs to');
SELECT public.admin_resolve_chat_report((SELECT report_id from public.admin_chat_reports() limit 1), 'actioned', 'Warned the shop');
select is((select count(*)::int from public.admin_chat_reports()), 0, 'actioned reports leave the open list');

-- ------------------------------------------------------------ discount + commission
SELECT public.admin_set_discount(tests.val('shop')::uuid, 15, 'Launch offer agreed with the owner');
select is((select app_discount_pct from public.partners where id = tests.val('shop')::uuid), 15::smallint, 'admins set a shop''s discount');
select is((select count(*)::int from public.audit_log where action in ('admin_update_issue', 'admin_resolve_chat_report', 'admin_set_discount')), 3,
  'every change is audited');
select results_eq($$select orders, commission_paise > 0 from public.admin_commission() where partner_id = tests.val('shop')::uuid$$,
  $$values (1, true)$$, 'commission per shop for this month');
select tests.logout();

select * from finish();
rollback;
