-- pgTAP: express on the bill only when chosen; commission on the work after
-- the discount; saved addresses (own only, up to 10, add / rename / delete).
begin;
create extension if not exists pgtap with schema extensions;

select plan(17);

select tests.create_user('olga', '+919811111111');
select tests.create_user('asha', '+919800000001');
select tests.create_user('bina', '+919800000002');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity, express_allowed)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 2, 10, true);
UPDATE public.partners set express_enabled = true, express_surcharge_pct = 50, pickup_enabled = true, pickup_radius_km = 5, pickup_fee_paise = 3000
  where id = tests.val('shop')::uuid;
SELECT public.set_app_discount(tests.val('shop')::uuid, 10);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

-- ------------------------------------------------------------ express
select tests.login_as('asha');
select tests.remember('plain', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'dropoff',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour')::text);
select results_eq($$select (b ->> 'express_pct')::int, (b ->> 'express_paise')::bigint, (b ->> 'total_paise')::bigint
  from (select public.get_order_bill(tests.val('plain')::uuid) b) x$$,
  $$values (0, 0::bigint, 14400::bigint)$$, 'no express chosen: nothing added (160 - 16 = 144)');
select tests.remember('fast', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 2000)), p_mode => 'pickup',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour',
  p_ready_date => ((now() at time zone 'Asia/Kolkata')::date + 1), p_express => true,
  p_pickup_address => 'Flat 4B, Sai Residency')::text);
select is((select express_pct from public.orders where id = tests.val('fast')::uuid), 50::smallint, 'express freezes the shop''s surcharge');
select results_eq($$select (b ->> 'items_paise')::bigint, (b ->> 'express_paise')::bigint, (b ->> 'discount_paise')::bigint,
  (b ->> 'pickup_fee_paise')::bigint, (b ->> 'total_paise')::bigint from (select public.get_order_bill(tests.val('fast')::uuid) b) x$$,
  $$values (16000::bigint, 8000::bigint, 2400::bigint, 3000::bigint, 24600::bigint)$$,
  'express + pickup: 160 + 80 express - 24 discount + 30 pickup = Rs 246');
select tests.logout();

select tests.login_as('olga');
UPDATE public.partners set express_surcharge_pct = 100 where id = tests.val('shop')::uuid;
select is((select express_pct from public.orders where id = tests.val('fast')::uuid), 50::smallint, 'a later surcharge change does not touch the order');
select is((public.get_order_bill(tests.val('fast')::uuid) ->> 'total_paise')::bigint, 24600::bigint, 'the shop sees the same bill');
select tests.logout();

-- commission on the work after the discount (no pickup fee)
UPDATE public.orders set status = 'completed', completed_at = now(), amount_paid_paise = 24600 where id = tests.val('fast')::uuid;
select is((select base_paise from public.commission_entries where order_id = tests.val('fast')::uuid), 21600::bigint,
  'commission base: 160 + 80 - 24 = Rs 216, pickup fee left out');

-- ------------------------------------------------------------ addresses
select tests.login_as('asha');
select lives_ok($$insert into public.customer_addresses (kind, address) values ('home', 'Flat 4B, Sai Residency, Patia')$$, 'save Home');
select lives_ok($$insert into public.customer_addresses (kind, name, address) values ('other', 'Mum''s place', 'Lane 3, Saheed Nagar')$$, 'save a named place');
select throws_ok($$insert into public.customer_addresses (kind, address) values ('office', 'abc')$$, '23514', null, 'an address needs 5 letters');
select throws_ok($$insert into public.customer_addresses (customer_id, kind, address) values ((select id from auth.users where phone = '919800000002'), 'home', 'Somewhere far')$$,
  '42501', null, 'nobody saves an address for someone else');
select lives_ok($$update public.customer_addresses set kind = 'office', name = null where kind = 'home'$$, 'rename Home to Office');
select is((select count(*)::int from public.customer_addresses where kind = 'office'), 1, 'the change is kept');
select lives_ok($$delete from public.customer_addresses where kind = 'other'$$, 'delete one');
select is((select count(*)::int from public.customer_addresses), 1, 'one left');
DO $$ begin for i in 1..9 loop insert into public.customer_addresses (address) values ('Lane ' || i || ', Patia'); end loop; end $$;
select throws_like($$insert into public.customer_addresses (address) values ('One too many, Patia')$$, '%up to 10%', 'no more than 10');
select tests.logout();

select tests.login_as('bina');
select is((select count(*)::int from public.customer_addresses), 0, 'others cannot read them');
DELETE from public.customer_addresses;
select tests.logout();
select tests.login_as('asha');
select is((select count(*)::int from public.customer_addresses), 10, 'or delete them');
select tests.logout();

select * from finish();
rollback;
