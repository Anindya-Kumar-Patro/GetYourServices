-- pgTAP: Section 6 step 1 — salons booked by time slot. Beauty categories;
-- services with a duration; the salon's seats and slot interval; free
-- slots from hours, holidays, bookings and blocked time; instant booking
-- that never gives away a full slot; the salon's offers and Dwaartak
-- coupons (one per booking, frozen on the order, on the bill); reschedule,
-- cancel (late cancels flagged), arrived, done, no-show; reminders and the
-- system no-show / completion; who may do what.
begin;
create extension if not exists pgtap with schema extensions;

select plan(55);

-- A time on a day from today (IST).
CREATE function tests.today()
returns date language sql stable security definer set search_path = '' as $$
  select (now() at time zone 'Asia/Kolkata')::date;
$$;
CREATE function tests.at(p_hhmm text, p_days integer default 1)
returns timestamptz language sql stable set search_path = '' as $$
  select ((tests.today() + p_days) + p_hhmm::time) at time zone 'Asia/Kolkata';
$$;
GRANT execute on function tests.today(), tests.at(text, integer) to public;

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('sita', '+919833333333');   -- staff
select tests.create_user('asha', '+919800000001');
select tests.create_user('bina', '+919800000002');
select tests.create_user('chitra', '+919800000003');
select tests.create_user('dev', '+919800000004');
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('hair', (SELECT id::text from public.service_categories where slug = 'hair'));
select tests.remember('spa', (SELECT id::text from public.service_categories where slug = 'spa'));

-- ------------------------------------------------------------ categories
select results_eq($$select slug from public.service_categories where vertical = 'beauty' and 'appointment' = any (flow_types) order by sort$$,
  $$values ('hair'), ('skin'), ('spa'), ('nails'), ('makeup'), ('grooming')$$, 'six beauty categories book by appointment');
select is((select visible_verticals from public.app_config), '{beauty}'::text[], 'the apps show salons and parlours only');

-- ------------------------------------------------------------ salon setup
select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Glow Salon', tests.val('patia')::int, 'Plot 4, Patia',
  array[tests.val('hair')::smallint, tests.val('spa')::smallint],
  p_shop_kind => 'hair_salon', p_serves => array['women', 'men'])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
select throws_ok($$insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise)
  values (tests.val('shop')::uuid, tests.val('hair')::smallint, 'Haircut', 'appointment', 'fixed', 50000)$$,
  '23514', null, 'an appointment service needs a duration and men / women / unisex');
INSERT into public.services (partner_id, category_id, custom_name, description, flow_type, pricing_mode, price_paise, duration_min, audience) values
  (tests.val('shop')::uuid, tests.val('hair')::smallint, 'Female haircut', 'Wash, cut and blow-dry', 'appointment', 'fixed', 50000, 45, 'women'),
  (tests.val('shop')::uuid, tests.val('spa')::smallint, 'Hair spa', 'Deep conditioning, head massage', 'appointment', 'from', 120000, 60, 'unisex'),
  (tests.val('shop')::uuid, tests.val('hair')::smallint, 'Male haircut', null, 'appointment', 'fixed', 20000, 30, 'men');
select tests.remember('cut', (SELECT id::text from public.services where custom_name = 'Female haircut'));
select tests.remember('hspa', (SELECT id::text from public.services where custom_name = 'Hair spa'));
select tests.remember('mcut', (SELECT id::text from public.services where custom_name = 'Male haircut'));
select is((select turnaround_days::int * 10000 + daily_capacity from public.services where id = tests.val('cut')::uuid), 1000,
  'appointment services fill ready days and daily capacity themselves');
select throws_ok($$select public.set_booking_settings(tests.val('shop')::uuid, 2, 7)$$, 'P0001', null,
  'the slot interval is in 5-minute steps');
SELECT public.set_booking_settings(tests.val('shop')::uuid, 2, 30);
select is((select seats::int * 1000 + slot_step_min from public.partners where id = tests.val('shop')::uuid), 2030,
  'the salon chose 2 seats and a slot every 30 minutes');
INSERT into public.partner_hours (partner_id, weekday, opens, closes)
  select tests.val('shop')::uuid, d, '09:00', '20:00' from generate_series(1, 7) d;
INSERT into public.partner_holidays (partner_id, from_date, to_date) values
  (tests.val('shop')::uuid, tests.today() + 3, tests.today() + 3);
UPDATE public.services set duration_min = 50 where id = tests.val('mcut')::uuid;
UPDATE public.services set duration_min = 30 where id = tests.val('mcut')::uuid;
select is((select version from public.services where id = tests.val('mcut')::uuid), 3, 'a new duration is a new version');
select tests.logout();

select tests.login_as('sita');
SELECT public.accept_invite(tests.val('c1'));
select throws_ok($$select public.set_booking_settings(tests.val('shop')::uuid, 3, 15)$$, '42501', null,
  'staff don''t change seats or the interval');
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);

-- ------------------------------------------------------------ free slots
select tests.as_anon();
select is((select count(*)::int from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 45)), 21,
  '45 minutes: every 30 minutes from 09:00 to 19:00 (it must end by 20:00)');
select is((select min(slot_start) from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 45)), tests.at('09:00'),
  'the first slot is at opening');
select is((select count(*)::int from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 105)), 19,
  'haircut + hair spa (105 min): the last start is 18:00');
select is((select count(*)::int from public.free_slots(tests.val('shop')::uuid, tests.today() + 3, 45)), 0, 'no slots on a holiday');
select is((select count(*)::int from public.free_slots(tests.val('shop')::uuid, tests.today() + 14, 45)), 0,
  'no slots beyond 14 days');
select is((select count(*)::int from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 45) where seats_left = 2), 21,
  'both seats are free');
select throws_ok($$select public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('10:00'))$$,
  '42501', null, 'booking needs a signed-in customer');
select tests.logout();

-- ------------------------------------------------------------ booking
select tests.login_as('asha');
select tests.remember('a1', public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('10:00'),
  p_notes => 'short layers')::text);
select results_eq($$select status::text, flow_type::text, slot_end, amount_estimated_paise from public.orders where id = tests.val('a1')::uuid$$,
  $$values ('confirmed'::text, 'appointment'::text, tests.at('10:45'), 50000::bigint)$$,
  'confirmed at once, 10:00 to 10:45, Rs 500');
select is((select label from public.order_items where order_id = tests.val('a1')::uuid), 'Female haircut', 'the service is on the order');
select throws_ok($$select public.book_appointment(tests.val('shop')::uuid, array[tests.val('mcut')::uuid], tests.at('10:15'))$$,
  'P0001', null, 'a time that isn''t a slot start can''t be booked');
select tests.logout();
select is((select count(*)::int from public.notifications where kind = 'new_booking' and order_id = tests.val('a1')::uuid), 2,
  'the owner and the staff are told about the booking');

select tests.login_as('bina');
select tests.remember('b1', public.book_appointment(tests.val('shop')::uuid, array[tests.val('hspa')::uuid], tests.at('10:00'))::text);
select tests.logout();
select tests.login_as('chitra');
select throws_ok($$select public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('10:30'))$$,
  'P0001', 'this time was just booked, choose another', 'both seats are taken at 10:30: no third booking');
select results_eq($$select seats_left from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 45)
  where slot_start in (tests.at('10:00'), tests.at('10:30'), tests.at('11:00')) order by slot_start$$,
  $$values (0), (0), (2)$$, 'full at 10:00 and 10:30, free again at 11:00 (bookings end at 10:45 and 11:00)');
select tests.remember('c1b', public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('11:00'))::text);
select tests.logout();

select tests.login_as('asha');
select tests.remember('a2', public.book_appointment(tests.val('shop')::uuid, array[tests.val('mcut')::uuid], tests.at('12:00'))::text);
select is((select seats_left from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 105) where slot_start = tests.at('11:00')), 1,
  'two bookings that never overlap take one seat, not two');
select throws_ok($$select public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('12:00'))$$,
  'P0001', 'you already have an appointment at this time', 'a customer can''t be in two places at once');
select tests.logout();

-- ------------------------------------------------------------ offers
select tests.login_as('olga');
INSERT into public.shop_offers (partner_id, title, kind, percent, max_discount_paise, from_time, to_time) values
  (tests.val('shop')::uuid, 'Afternoon 20% off', 'percent', 20, 15000, '11:00', '16:00');
INSERT into public.shop_offers (partner_id, title, kind, flat_paise, min_bill_paise) values
  (tests.val('shop')::uuid, 'Rs 100 off above Rs 1000', 'flat', 10000, 100000);
select tests.remember('afternoon', (SELECT id::text from public.shop_offers where title = 'Afternoon 20% off'));
select tests.remember('flat', (SELECT id::text from public.shop_offers where title like 'Rs 100%'));
select tests.logout();

select tests.login_as('boss', 'aal2');
select tests.remember('first50', public.admin_save_coupon(null, ' first50 ', 'First booking 50% off', 'percent', 50, null,
  0, 10000, null, null, true, 1, null, true)::text);
select is((select code from public.coupons where id = tests.val('first50')::uuid), 'FIRST50', 'the code is kept in capitals');
select tests.logout();

select tests.login_as('asha');
select throws_ok($$select public.admin_save_coupon(null, 'FREE', 'Free', 'percent', 90, null, 0, null, null, null, false, 1, null, true)$$,
  '42501', null, 'only a super admin makes coupons');
select is((select count(*)::int from public.coupons), 0, 'customers can''t list coupons');
select throws_ok($$insert into public.shop_offers (partner_id, title, kind, percent) values (tests.val('shop')::uuid, 'Mine', 'percent', 90)$$,
  '42501', null, 'customers can''t make offers');
select results_eq($$select title, discount_paise, reason, best from public.booking_offers(tests.val('shop')::uuid,
    array[tests.val('cut')::uuid, tests.val('hspa')::uuid], tests.at('14:00')) where source = 'shop' order by title$$,
  $$values ('Afternoon 20% off'::text, 15000::bigint, null::text, true), ('Rs 100 off above Rs 1000', 10000, null, false)$$,
  'Rs 1700 at 14:00: 20% capped at Rs 150 beats Rs 100 off, and is picked');
select is((select reason from public.booking_offers(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('10:00'))
  where id = tests.val('afternoon')::uuid), 'not_at_this_time', 'the afternoon offer doesn''t apply at 10:00');
select is((select reason from public.booking_offers(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('14:00'))
  where id = tests.val('flat')::uuid), 'below_min_bill', 'Rs 100 off needs Rs 1000');
select is((select reason from public.booking_offers(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('14:00'), 'first50')
  where source = 'coupon'), 'not_at_this_salon', 'a typed coupon the salon hasn''t accepted is shown with why');
select tests.logout();

select tests.login_as('sita');
select throws_ok($$select public.set_coupon_accepted(tests.val('shop')::uuid, tests.val('first50')::uuid, true)$$, '42501', null,
  'staff don''t accept coupons (the salon pays for them)');
select tests.logout();
select tests.login_as('olga');
SELECT public.set_coupon_accepted(tests.val('shop')::uuid, tests.val('first50')::uuid, true);
select tests.logout();

select tests.login_as('dev');
select throws_ok($$select public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('14:00'),
  tests.val('afternoon')::uuid, 'FIRST50')$$, 'P0001', 'use one offer or one coupon', 'one offer per booking');
select tests.remember('d1', public.book_appointment(tests.val('shop')::uuid, array[tests.val('cut')::uuid], tests.at('14:00'),
  p_coupon => 'first50')::text);
select results_eq($$select b ->> 'offer_code', (b ->> 'offer_paise')::bigint, (b ->> 'total_paise')::bigint
    from (select public.get_order_bill(tests.val('d1')::uuid) b) x$$,
  $$values ('FIRST50'::text, 10000::bigint, 40000::bigint)$$, 'the bill: Rs 500, coupon -Rs 100 (50% capped), Rs 400 to pay');
select throws_ok($$select public.book_appointment(tests.val('shop')::uuid, array[tests.val('mcut')::uuid], tests.at('17:00'),
  p_coupon => 'FIRST50')$$, 'P0001', null, 'a once-per-customer coupon can''t be used twice');
select tests.remember('d2', public.book_appointment(tests.val('shop')::uuid, array[tests.val('mcut')::uuid], tests.at('15:00'),
  tests.val('afternoon')::uuid)::text);
select is(public.reschedule_appointment(tests.val('d2')::uuid, tests.at('17:00')), false,
  'moved out of the afternoon: the afternoon offer is dropped');
select results_eq($$select slot_start, shop_offer_id, offer from public.orders where id = tests.val('d2')::uuid$$,
  $$values (tests.at('17:00'), null::uuid, null::jsonb)$$, 'the new time, without the offer');
select tests.logout();
select is((select count(*)::int from public.notifications where kind = 'booking_rescheduled' and order_id = tests.val('d2')::uuid), 2,
  'the salon is told about the new time');

-- ------------------------------------------------------------ blocked time
select tests.login_as('sita');
select tests.remember('blk', public.block_time(tests.val('shop')::uuid, tests.at('18:00'), tests.at('19:00'), null, 'walk-ins')::text);
select is((select seats_left from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 30) where slot_start = tests.at('18:00')), 0,
  'blocked time takes every seat');
select tests.logout();
select tests.login_as('asha');
select is((select count(*)::int from public.appointment_blocks), 0, 'customers don''t see blocked time');
select tests.logout();
select tests.login_as('sita');
SELECT public.unblock_time(tests.val('blk')::uuid);
select is((select seats_left from public.free_slots(tests.val('shop')::uuid, tests.today() + 1, 30) where slot_start = tests.at('18:00')), 2,
  'unblocked');
select tests.logout();

-- ------------------------------------------------------------ the visit
select tests.login_as('sita');
select throws_ok($$select public.transition_order(tests.val('a1')::uuid, 'in_progress')$$, 'P0001', null,
  'too early to mark tomorrow''s customer arrived');
select tests.logout();
UPDATE public.orders set slot_start = now() - interval '5 minutes', slot_end = now() + interval '40 minutes'
  where id in (tests.val('a1')::uuid, tests.val('c1b')::uuid);
select tests.login_as('asha');
select throws_ok($$select public.complete_appointment(tests.val('a1')::uuid, null, 50000, 'cash')$$, '42501', null,
  'only the salon closes a visit');
select tests.logout();
select tests.login_as('sita');
SELECT public.transition_order(tests.val('a1')::uuid, 'in_progress');
SELECT public.complete_appointment(tests.val('a1')::uuid, 60000, 60000, 'upi');
select results_eq($$select status::text, amount_final_paise, amount_paid_paise, payment_mode from public.orders where id = tests.val('a1')::uuid$$,
  $$values ('completed'::text, 60000::bigint, 60000::bigint, 'upi'::text)$$, 'done: Rs 600 paid by UPI');
select throws_ok($$select public.transition_order(tests.val('c1b')::uuid, 'no_show', 'did not come')$$, 'P0001', null,
  'not a no-show 5 minutes after the start');
select tests.logout();
UPDATE public.orders set slot_start = now() - interval '20 minutes', slot_end = now() + interval '25 minutes'
  where id = tests.val('c1b')::uuid;
select tests.login_as('sita');
SELECT public.transition_order(tests.val('c1b')::uuid, 'no_show', 'did not come');
select tests.logout();
select is((select count(*)::int from public.notifications where kind = 'booking_no_show' and order_id = tests.val('c1b')::uuid), 1,
  'the customer is told it was marked a no-show');
select tests.login_as('sita');
SELECT public.complete_appointment(tests.val('c1b')::uuid, null, 50000, 'cash');
select is((select status::text from public.orders where id = tests.val('c1b')::uuid), 'completed',
  'a no-show marked by mistake can be closed the same day');
select tests.logout();

-- ------------------------------------------------------------ cancel
select tests.login_as('bina');
SELECT public.transition_order(tests.val('b1')::uuid, 'cancelled_by_customer', 'plans changed');
select is((select late_cancel from public.orders where id = tests.val('b1')::uuid), false, 'cancelled in time');
select tests.remember('b2', public.book_appointment(tests.val('shop')::uuid, array[tests.val('mcut')::uuid], tests.at('16:00'))::text);
select tests.logout();
UPDATE public.orders set slot_start = now() + interval '1 hour', slot_end = now() + interval '90 minutes'
  where id = tests.val('b2')::uuid;
select tests.login_as('bina');
select throws_ok($$select public.reschedule_appointment(tests.val('b2')::uuid, tests.at('17:30'))$$, 'P0001', null,
  'within 2 hours the customer can''t move it');
SELECT public.transition_order(tests.val('b2')::uuid, 'cancelled_by_customer', 'stuck in traffic');
select is((select late_cancel from public.orders where id = tests.val('b2')::uuid), true, 'a cancel within 2 hours is flagged late');
select tests.logout();
select is((select count(*)::int from public.notifications where kind = 'booking_cancelled' and order_id = tests.val('b2')::uuid), 2,
  'the salon is told about the cancel');

-- ------------------------------------------------------------ timers
UPDATE public.orders set slot_start = now() + interval '90 minutes', slot_end = now() + interval '120 minutes',
  created_at = now() - interval '1 day' where id = tests.val('a2')::uuid;
UPDATE public.orders set slot_start = now() - interval '3 hours', slot_end = now() - interval '2 hours'
  where id = tests.val('d1')::uuid;
UPDATE public.orders set slot_start = now() - interval '8 hours', slot_end = now() - interval '7 hours'
  where id = tests.val('d2')::uuid;
UPDATE public.orders set status = 'in_progress' where id = tests.val('d2')::uuid;
SELECT private.run_timers();
select results_eq($$select (select reminded_at is not null from public.orders where id = tests.val('a2')::uuid),
    (select count(*)::int from public.notifications where kind = 'booking_reminder' and order_id = tests.val('a2')::uuid)$$,
  $$values (true, 1)$$, 'a reminder 2 hours before');
select is((select status::text from public.orders where id = tests.val('d1')::uuid), 'no_show', 'nobody marked the visit: no-show');
select is((select status::text from public.orders where id = tests.val('d2')::uuid), 'completed', 'arrived but never closed: completed');
SELECT private.run_timers();
select is((select count(*)::int from public.notifications where kind = 'booking_reminder' and order_id = tests.val('a2')::uuid), 1,
  'one reminder only');

select * from finish();
rollback;
