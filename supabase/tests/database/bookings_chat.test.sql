-- pgTAP: Section 5 step 1 — app-booking discount, pickup, the bill,
-- commission, chat (ask + order threads, photos, blocks, reports, admin
-- access), notifications (dedupe, quiet hours), push tokens, clean-up.
begin;
create extension if not exists pgtap with schema extensions;

select plan(84);

-- ------------------------------------------------------------ fixtures
select tests.create_user('olga', '+919811111111');   -- owner EMP-01
select tests.create_user('sita', '+919833333333');   -- staff EMP-02
select tests.create_user('pia', '+919877777777');    -- owner of another shop
select tests.create_user('asha', '+919800000001');   -- customer
select tests.create_user('bina', '+919800000002');   -- another customer
select tests.create_user('noph');                    -- no verified mobile
select tests.create_user('boss');
select tests.make_admin('boss', 'super_admin');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.remember('c1', public.create_invite(tests.val('shop')::uuid, '+919833333333', 'staff'));
INSERT into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
  values (tests.val('shop')::uuid, tests.val('laundry')::smallint, (SELECT id from public.garment_types where slug = 'wash_fold'), 'quick_job', 'per_kg', 8000, 1, 10);
UPDATE public.partners set pickup_enabled = true, pickup_radius_km = 5, pickup_fee_paise = 3000 where id = tests.val('shop')::uuid;
update public.partner_private set upi_id = 'olgalaundry@okaxis' where partner_id = tests.val('shop')::uuid;
select tests.logout();
select tests.login_as('pia');
select tests.remember('other', public.create_shop('Pia Press', tests.val('patia')::int, 'Lane 2, Patia', array[tests.val('laundry')::smallint])::text);
select tests.logout();
select tests.login_as('sita');
select tests.remember('j1', public.accept_invite(tests.val('c1'))::text);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);
select tests.remember('wash', (SELECT id::text from public.services where partner_id = tests.val('shop')::uuid));

-- ------------------------------------------------------------ discount
select tests.login_as('sita');
select throws_ok($$select public.set_app_discount(tests.val('shop')::uuid, 10)$$, '42501', null, 'staff cannot set the app discount');
select tests.logout();
select tests.login_as('olga');
select throws_like($$select public.set_app_discount(tests.val('shop')::uuid, 31)$$, '%0 to 30%', 'more than 30 % is refused');
select lives_ok($$select public.set_app_discount(tests.val('shop')::uuid, 10)$$, 'the owner sets 10 %');
select throws_ok($$update public.partners set app_discount_pct = 30 where id = tests.val('shop')::uuid$$, '42501', null,
  'the discount column cannot be written directly');
select tests.logout();
select tests.as_anon();
select is((select app_discount_pct from public.partners where id = tests.val('shop')::uuid), 10::smallint, 'anyone sees the shop''s discount');
select tests.logout();

-- ------------------------------------------------------------ booking with pickup
select tests.login_as('asha');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 3000)), p_mode => 'pickup',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour')$$, '%pickup address%', 'pickup needs an address');
select throws_like($$select public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 3000)), p_mode => 'pickup',
  p_pickup_address => 'Flat 4B, Sai Residency, Patia')$$, '%pickup time%', 'pickup needs a time');
select tests.remember('o1', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 3000)), p_mode => 'pickup',
  p_slot_start => now() + interval '1 day', p_slot_end => now() + interval '1 day 1 hour',
  p_pickup_address => '  Flat 4B, Sai Residency, Patia ')::text);
select results_eq($$select discount_pct, pickup_fee_paise, pickup_address from public.orders where id = tests.val('o1')::uuid$$,
  $$values (10::smallint, 3000::bigint, 'Flat 4B, Sai Residency, Patia')$$, 'the order freezes the discount, the pickup fee and the address');
select tests.remember('o2', public.create_order_request(tests.val('shop')::uuid,
  jsonb_build_array(jsonb_build_object('service_id', tests.val('wash'), 'weight_g', 1000)), p_mode => 'dropoff',
  p_pickup_address => 'ignored for drop-off')::text);
select results_eq($$select pickup_fee_paise, pickup_address from public.orders where id = tests.val('o2')::uuid$$,
  $$values (0::bigint, null::text)$$, 'drop-off has no pickup fee or address');
select is(public.get_order_bill(tests.val('o1')::uuid) - 'lines' - 'express_pct' - 'express_paise' - 'order_code' - 'status' - 'paid_at' - 'payee_name',
  jsonb_build_object('basis', 'estimate', 'items_paise', 24000, 'discount_pct', 10, 'discount_paise', 2400,
                     'pickup_fee_paise', 3000, 'total_paise', 24600, 'amount_paid_paise', null, 'payment_mode', null, 'upi_id', null),
  'estimate bill: 3 kg x Rs 80 = 240, less 10 % = 216, + Rs 30 pickup = Rs 246; no UPI ID yet');
select is(jsonb_array_length(public.get_order_bill(tests.val('o1')::uuid) -> 'lines'), 1, 'the bill lists the items');
select tests.logout();
select tests.login_as('bina');
select throws_like($$select public.get_order_bill(tests.val('o1')::uuid)$$, '%unknown order%', 'another customer cannot see the bill');
select tests.logout();
select tests.login_as('olga');
SELECT public.set_app_discount(tests.val('shop')::uuid, 20);
select is((select discount_pct from public.orders where id = tests.val('o1')::uuid), 10::smallint, 'a later discount change does not touch booked orders');
select tests.logout();

-- ------------------------------------------------------------ receipt, payment, commission
select tests.login_as('sita');
SELECT public.transition_order(tests.val('o1')::uuid, 'accepted');
select is(public.record_receipt(tests.val('o1')::uuid, 26000), 'received', 'the shop weighs 3.25 kg');
select results_eq($$select (b ->> 'basis'), (b ->> 'items_paise')::bigint, (b ->> 'discount_paise')::bigint, (b ->> 'total_paise')::bigint
                    from public.get_order_bill(tests.val('o1')::uuid) b$$,
  $$values ('final', 26000::bigint, 2600::bigint, 26400::bigint)$$, 'final bill: 260 - 26 + 30 = Rs 264');
select tests.logout();
select tests.login_as('asha');
select is(public.get_order_bill(tests.val('o1')::uuid) ->> 'upi_id', 'olgalaundry@okaxis', 'the customer gets the shop''s UPI ID once the shop has the items');
select is(public.get_order_bill(tests.val('o2')::uuid) ->> 'upi_id', null, 'not before');
select tests.logout();
select tests.login_as('sita');
SELECT public.transition_order(tests.val('o1')::uuid, 'ready');
SELECT public.deliver_order(tests.val('o1')::uuid, 26400, 'upi');
select is((select count(*)::int from public.commission_entries), 0, 'no commission before the order completes (and staff see none)');
select tests.logout();
select ok(private.system_move(tests.val('o1')::uuid, 'completed', null), 'the order completes');
select results_eq($$select base_paise, commission_paise, month from public.commission_entries where order_id = tests.val('o1')::uuid$$,
  $$select 23400::bigint, round(23400 * commission_rate_bps / 10000.0)::bigint,
           date_trunc('month', now() at time zone 'Asia/Kolkata')::date
    from public.orders where id = tests.val('o1')::uuid$$,
  'commission on the items after the discount (Rs 234; not the pickup fee), in this IST month');
select tests.login_as('olga');
select is((select count(*)::int from public.commission_entries), 1, 'the owner sees the commission');
select throws_ok($$insert into public.commission_entries (order_id, partner_id, month, base_paise, rate_bps, commission_paise)
  values (tests.val('o2')::uuid, tests.val('shop')::uuid, '2026-12-01', 0, 0, 0)$$, '42501', null, 'nobody writes commission directly');
select tests.logout();
select tests.login_as('sita');
select is((select count(*)::int from public.commission_entries), 0, 'staff do not');
select tests.logout();
select tests.login_as('asha');
select is((select count(*)::int from public.commission_entries), 0, 'customers do not');
select tests.logout();

-- ------------------------------------------------------------ ask the shop
select tests.login_as('noph');
select throws_like($$select public.open_shop_chat(tests.val('shop')::uuid)$$, '%verify your mobile%', 'chat needs a verified mobile');
select tests.logout();
select tests.login_as('olga');
select throws_like($$select public.open_shop_chat(tests.val('shop')::uuid)$$, '%work at this shop%', 'staff cannot ask their own shop');
select tests.logout();
select tests.login_as('asha');
select tests.remember('t1', public.open_shop_chat(tests.val('shop')::uuid)::text);
select is(public.open_shop_chat(tests.val('shop')::uuid)::text, tests.val('t1'), 'one ask thread per customer and shop');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, '   ')$$, '%write a message%', 'an empty message is refused');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, repeat('a', 2001))$$, '%2000 characters%', 'so is a very long one');
select tests.remember('m1', public.send_chat_message(tests.val('t1')::uuid, 'Do you iron silk sarees?')::text);
select tests.logout();
select is((select count(*)::int from public.notifications where thread_id = tests.val('t1')::uuid and audience = 'shop'
           and kind = 'chat_message' and user_id in (tests.uid('olga'), tests.uid('sita'))), 2, 'everyone at the shop who answers is notified');
select is((select count(*)::int from public.notifications where thread_id = tests.val('t1')::uuid and params::text like '%silk%'), 0,
  'the message text is never in a notification');

select tests.login_as('sita');
select tests.remember('m2', public.send_chat_message(tests.val('t1')::uuid, 'Yes, Rs 60 per saree')::text);
select is((select employee_code from public.chat_messages where id = tests.val('m2')::uuid), 'EMP-02', 'shop messages carry the EMP ID');
SELECT public.send_chat_message(tests.val('t1')::uuid, 'Open till 8 pm');
select lives_ok($$select public.mark_chat_read(tests.val('t1')::uuid)$$, 'staff mark the chat read');
select is((select count(*)::int from public.notifications where thread_id = tests.val('t1')::uuid and read_at is null), 0,
  'which clears their chat notifications');
select tests.logout();
select is((select count(*)::int from public.notifications where user_id = tests.uid('asha') and thread_id = tests.val('t1')::uuid), 1,
  'the customer is notified once for two quick replies');
select is((select count(*)::int from public.notifications where user_id = tests.uid('olga') and thread_id = tests.val('t1')::uuid and read_at is null), 1,
  'the owner''s notification stays unread (read markers are per person)');

select tests.login_as('bina');
select is((select count(*)::int from public.chat_threads where id = tests.val('t1')::uuid), 0, 'another customer cannot see the thread');
select is((select count(*)::int from public.chat_messages where thread_id = tests.val('t1')::uuid), 0, 'or its messages');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, 'hi')$$, '%unknown chat%', 'or write in it');
select tests.logout();
select tests.login_as('pia');
select is((select count(*)::int from public.chat_messages where thread_id = tests.val('t1')::uuid), 0, 'another shop cannot read it');
select tests.logout();

-- ------------------------------------------------------------ photos
select tests.login_as('asha');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, null, tests.val('t1') || '/missing.jpg')$$, '%photo not found%',
  'a photo must be uploaded first');
select lives_ok($$insert into storage.objects (bucket_id, name, owner) values ('chat-photos', tests.val('t1') || '/stain.jpg', tests.uid('asha'))$$,
  'the customer uploads a chat photo');
select tests.remember('m3', public.send_chat_message(tests.val('t1')::uuid, null, tests.val('t1') || '/stain.jpg')::text);
select is((select photo_path from public.chat_messages where id = tests.val('m3')::uuid), tests.val('t1') || '/stain.jpg', 'and sends it');
select tests.logout();
select tests.login_as('bina');
select throws_ok($$insert into storage.objects (bucket_id, name, owner) values ('chat-photos', tests.val('t1') || '/x.jpg', tests.uid('bina'))$$,
  '42501', null, 'others cannot upload into the thread');
select is((select count(*)::int from storage.objects where bucket_id = 'chat-photos'), 0, 'or see its photos');
select tests.logout();
select tests.login_as('sita');
select is((select count(*)::int from storage.objects where bucket_id = 'chat-photos'), 1, 'the shop sees the photo');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, null, tests.val('t1') || '/stain.jpg')$$, '%photo not found%',
  'nobody can send someone else''s upload');
select tests.logout();

-- ------------------------------------------------------------ blocking
select tests.login_as('sita');
SELECT public.set_chat_blocked(tests.val('t1')::uuid, true);
select tests.logout();
select tests.login_as('asha');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, 'hello?')$$, '%blocked%', 'a blocked thread takes no messages');
select tests.logout();
select tests.login_as('sita');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, 'sorry')$$, '%blocked%', 'from either side');
SELECT public.set_chat_blocked(tests.val('t1')::uuid, false);
select tests.logout();
select tests.login_as('asha');
select lives_ok($$select public.send_chat_message(tests.val('t1')::uuid, 'Thanks')$$, 'after unblocking it works again');
select tests.logout();

-- ------------------------------------------------------------ reports and admin access
select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.chat_threads where id = tests.val('t1')::uuid), 0, 'admins cannot read a chat nobody reported');
select tests.logout();
select tests.login_as('asha');
select throws_like($$select public.report_chat_message(tests.val('m1')::uuid, 'spam')$$, '%other side%', 'you cannot report your own message');
select throws_like($$select public.report_chat_message(tests.val('m2')::uuid, 'other')$$, '%chat_reports%', '"other" needs a note');
select lives_ok($$select public.report_chat_message(tests.val('m2')::uuid, 'abusive', 'Rude reply')$$, 'the customer reports a shop message');
select throws_like($$select public.report_chat_message(tests.val('m2')::uuid, 'spam')$$, '%already reported%', 'once');
select is((select count(*)::int from public.chat_reports), 1, 'the reporter sees their report');
select tests.logout();
select tests.login_as('sita');
select is((select count(*)::int from public.chat_reports), 0, 'the other side does not');
select tests.logout();
select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.chat_messages where thread_id = tests.val('t1')::uuid), 5, 'admins read a reported chat');
select tests.logout();

-- ------------------------------------------------------------ order chat
select tests.login_as('asha');
select tests.remember('t2', public.open_order_chat(tests.val('o2')::uuid)::text);
select tests.logout();
select tests.login_as('sita');
select is(public.open_order_chat(tests.val('o2')::uuid)::text, tests.val('t2'), 'customer and shop share one chat per order');
select tests.logout();
select tests.login_as('bina');
select throws_like($$select public.open_order_chat(tests.val('o2')::uuid)$$, '%unknown order%', 'nobody else opens it');
select tests.logout();
select tests.login_as('asha');
select tests.remember('t3', public.open_order_chat(tests.val('o1')::uuid)::text);
select lives_ok($$select public.send_chat_message(tests.val('t3')::uuid, 'Collected, thanks')$$, 'a just-completed order still chats');
select tests.logout();
UPDATE public.orders set completed_at = now() - interval '8 days' where id = tests.val('o1')::uuid;
select tests.login_as('asha');
select throws_like($$select public.send_chat_message(tests.val('t3')::uuid, 'One more thing')$$, '%closed%', 'the order chat closes 7 days after the order ends');
select tests.logout();
select tests.login_as('boss', 'aal2');
select is((select count(*)::int from public.chat_threads where id in (tests.val('t2')::uuid, tests.val('t3')::uuid)), 0,
  'admins still cannot read unreported chats');
select tests.logout();

-- ------------------------------------------------------------ notifications
select tests.login_as('asha');
select is((select count(*)::int from public.notifications where user_id <> tests.uid('asha')), 0, 'people see only their own notifications');
select ok(public.mark_notifications_read() >= 1, 'mark all read');
select is((select count(*)::int from public.notifications where read_at is null), 0, 'nothing unread');
select throws_ok($$update public.notifications set read_at = null$$, '42501', null, 'notifications cannot be edited directly');
select throws_ok($$insert into public.chat_messages (thread_id, sender_role, body) values (tests.val('t1')::uuid, 'shop', 'fake')$$,
  '42501', null, 'messages cannot be written directly');
select tests.logout();
select ok(private.notify(tests.uid('bina'), 'customer', 'order_ready', '{}', p_dedupe => 'x') is not null, 'a notification is queued');
select ok(private.notify(tests.uid('bina'), 'customer', 'order_ready', '{}', p_dedupe => 'x') is null, 'the same one within 10 minutes is not');
select ok((select case when (now() at time zone 'Asia/Kolkata')::time >= '21:00' or (now() at time zone 'Asia/Kolkata')::time < '08:00'
                       then (push_after at time zone 'Asia/Kolkata')::time = '08:00' and push_after > now()
                       else push_after <= now() end
           from public.notifications where user_id = tests.uid('bina') and dedupe_key = 'x'),
  'non-urgent pushes wait for 08:00 IST during quiet hours, otherwise go now');
select tests.remember('n_urgent', private.notify(tests.uid('bina'), 'customer', 'order_ready', '{}', p_urgent => true)::text);
select ok((select push_after <= now() from public.notifications where id = tests.val('n_urgent')::uuid), 'urgent pushes go at once');
select throws_ok($$select private.notify(tests.uid('bina'), 'customer', 'Bad Kind!', '{}')$$, '23514', null, 'kinds are template names');

-- ------------------------------------------------------------ push tokens
select tests.login_as('asha');
SELECT public.register_push_token(repeat('t', 40), 'customer', 'android');
select is((select count(*)::int from public.push_tokens), 1, 'the device token is saved');
select throws_ok($$select public.register_push_token(repeat('u', 40), 'customer', 'blackberry')$$, '23514', null, 'known platforms only');
select tests.logout();
select tests.login_as('bina');
SELECT public.register_push_token(repeat('t', 40), 'customer', 'android');
select is((select count(*)::int from public.push_tokens), 1, 'signing in on the same phone moves the token');
SELECT public.register_push_token(repeat('w', 30) || g, 'customer', 'web') from generate_series(10, 21) g;
select is((select count(*)::int from public.push_tokens), 10, 'at most 10 devices per person and app');
SELECT public.unregister_push_token(repeat('w', 30) || 21);
select is((select count(*)::int from public.push_tokens), 9, 'sign-out removes the token');
select tests.logout();
select tests.login_as('asha');
select is((select count(*)::int from public.push_tokens), 0, 'the previous person no longer gets that phone''s pushes');
select tests.logout();

-- ------------------------------------------------------------ anon
select tests.as_anon();
select throws_ok($$select public.open_shop_chat(tests.val('shop')::uuid)$$, '42501', null, 'anon cannot chat');
select throws_ok($$select count(*) from public.chat_messages$$, '42501', null, 'or read messages');
select tests.logout();

-- ------------------------------------------------------------ clean-up
UPDATE public.chat_messages set created_at = now() - interval '366 days' where id = tests.val('m3')::uuid;
SELECT private.purge_expired_data();
select is((select count(*)::int from public.chat_messages where id = tests.val('m3')::uuid), 0, 'messages older than a year are deleted');
select is((select count(*)::int from private.storage_deletions where bucket = 'chat-photos' and path = tests.val('t1') || '/stain.jpg'), 1,
  'and their photos queued for deletion');
select is((select pickup_address from public.orders where id = tests.val('o1')::uuid), null,
  'the pickup address is cleared 7 days after the order ends');

select * from finish();
rollback;
