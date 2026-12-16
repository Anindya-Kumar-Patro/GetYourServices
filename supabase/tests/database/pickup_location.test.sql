-- pgTAP: the exact pickup spot — saved with an address, frozen on a pickup
-- order, seen by the order's shop, cleared 7 days after the order ends.
begin;
create extension if not exists pgtap with schema extensions;

select plan(10);

select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.create_user('bina', '+919800000002');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
UPDATE public.partners set pickup_enabled = true, pickup_radius_km = 5 where id = tests.val('shop')::uuid;
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

select tests.login_as('asha');
select lives_ok($$insert into public.customer_addresses (kind, address, lat, lng) values ('home', 'Flat 4B, Sai Residency', 20.3533, 85.8195)$$,
  'a saved address can carry the spot');
select throws_ok($$insert into public.customer_addresses (kind, address, lat) values ('office', 'Infocity, Patia', 20.35)$$,
  '23514', null, 'both coordinates or neither');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'pickup',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour',
  p_pickup_address => 'Flat 4B, Sai Residency', p_pickup_lat => 91, p_pickup_lng => 85.8)$$, '%not valid%', 'a spot off the globe is refused');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'pickup',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour',
  p_pickup_address => 'Flat 4B, Sai Residency', p_pickup_lat => 20.3533, p_pickup_lng => 85.8195)::text);
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 1000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour',
  p_pickup_lat => 20.3533, p_pickup_lng => 85.8195)::text);
select tests.logout();
select results_eq($$select pickup_lat, pickup_lng from public.orders where id = tests.val('o1')::uuid$$,
  $$values (20.3533::double precision, 85.8195::double precision)$$, 'a pickup order keeps the spot');
select results_eq($$select pickup_lat, pickup_lng from public.orders where id = tests.val('o2')::uuid$$,
  $$values (null::double precision, null::double precision)$$, 'a drop-off keeps none');

select tests.login_as('olga');
select is((select pickup_lat from public.orders where id = tests.val('o1')::uuid), 20.3533::double precision, 'the shop sees the spot on its order');
select tests.logout();
select tests.login_as('bina');
select is((select count(*)::int from public.orders where id = tests.val('o1')::uuid), 0, 'other customers don''t');
select is((select count(*)::int from public.customer_addresses), 0, 'nor anyone''s saved spot');
select tests.logout();

UPDATE public.orders set status = 'cancelled_by_customer', cancelled_at = now() - interval '8 days' where id = tests.val('o1')::uuid;
SELECT private.purge_expired_data();
select results_eq($$select pickup_address, pickup_lat, pickup_lng from public.orders where id = tests.val('o1')::uuid$$,
  $$values (null::text, null::double precision, null::double precision)$$, '7 days after the order ends the address and spot are cleared');
select tests.login_as('asha');
select is((select lat from public.customer_addresses where kind = 'home'), 20.3533::double precision, 'the saved address keeps its spot');
select tests.logout();

select * from finish();
rollback;
