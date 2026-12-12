-- pgTAP: Section 5 step 6 — customers report a problem on their order;
-- only they and admins read it; one open report per order; photos must be
-- their own uploads on that order. Customers also read their order history
-- and photos (timeline, revisions).
begin;
create extension if not exists pgtap with schema extensions;

select plan(13);

select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.create_user('bina', '+919800000002');
select tests.create_user('boss');
select tests.make_admin('boss', 'support');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

select tests.login_as('asha');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 hour', p_slot_end => now() + interval '2 hours')::text);
select tests.logout();
select tests.login_as('olga');
SELECT public.transition_order(tests.val('o1')::uuid, 'accepted');
SELECT public.revise_ready_date(tests.val('o1')::uuid, (now() at time zone 'Asia/Kolkata')::date + 4, 'Dryer is being repaired');
select tests.logout();

-- ------------------------------------------------------------ history
select tests.login_as('asha');
select results_eq($$select kind from public.order_events where order_id = tests.val('o1')::uuid order by id$$,
  $$values ('created'::text), ('status'::text), ('date_revised'::text)$$, 'the customer reads the order''s history');
select ok((select note from public.order_events where order_id = tests.val('o1')::uuid and kind = 'date_revised') like '%Dryer is being repaired',
  'with the reason the date moved');
select tests.logout();
select tests.login_as('bina');
select is((select count(*)::int from public.order_events where order_id = tests.val('o1')::uuid), 0, 'others don''t');
select tests.logout();

-- ------------------------------------------------------------ report a problem
INSERT into storage.objects (bucket_id, name, owner_id) values ('order-media', tests.val('o1') || '/issue-1.jpg', tests.uid('asha')::text);
INSERT into storage.objects (bucket_id, name, owner_id) values ('order-media', tests.val('o1') || '/shop-1.jpg', tests.uid('olga')::text);
select tests.login_as('asha');
select throws_like($$select public.raise_order_issue(tests.val('o1')::uuid, 'other')$$, '%what happened%', '"something else" needs a note');
select throws_like($$select public.raise_order_issue(tests.val('o1')::uuid, 'damaged', null, array[tests.val('o1') || '/shop-1.jpg'])$$,
  '%photo not found%', 'only the customer''s own uploads can be attached');
select lives_ok($$select public.raise_order_issue(tests.val('o1')::uuid, 'late', 'Still not picked up', array[tests.val('o1') || '/issue-1.jpg'])$$,
  'the customer reports a problem with a photo');
select results_eq($$select reason, status, cardinality(photo_paths) from public.order_issues where order_id = tests.val('o1')::uuid$$,
  $$values ('late'::text, 'open'::text, 1)$$, 'it is open, with the photo');
select throws_like($$select public.raise_order_issue(tests.val('o1')::uuid, 'damaged')$$, '%already open%', 'one open report per order');
select throws_ok($$insert into public.order_issues (order_id, customer_id, partner_id, reason) values (tests.val('o1')::uuid, auth.uid(), tests.val('shop')::uuid, 'late')$$,
  '42501', null, 'reports are only made through the function');
select tests.logout();

select tests.login_as('bina');
select throws_like($$select public.raise_order_issue(tests.val('o1')::uuid, 'late')$$, '%unknown order%', 'nobody reports on someone else''s order');
select is((select count(*)::int from public.order_issues), 0, 'or reads it');
select tests.logout();
select tests.login_as('olga');
select is((select count(*)::int from public.order_issues), 0, 'the shop isn''t shown the report');
select tests.logout();
select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.order_issues where order_id = tests.val('o1')::uuid), 1, 'Dwaartak support reads it');
select tests.logout();

select * from finish();
rollback;
