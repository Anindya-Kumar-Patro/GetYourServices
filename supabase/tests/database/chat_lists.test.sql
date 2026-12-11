-- pgTAP: Section 5 step 4 — chat lists (each side sees its own, unread,
-- blocks, closed) and "Ask the shop" questions in the reply rate.
begin;
create extension if not exists pgtap with schema extensions;

select plan(16);

select tests.create_user('olga', '+919811111111');   -- owner
select tests.create_user('pia', '+919877777777');    -- owner of another shop
select tests.create_user('c1', '+919800000001');
select tests.create_user('c2', '+919800000002');
select tests.create_user('c3', '+919800000003');
select tests.create_user('c4', '+919800000004');
select tests.create_user('c5', '+919800000005');
UPDATE public.profiles set display_name = 'Asha' where id = tests.uid('c1');
select tests.remember('patia', (SELECT id::text from public.areas where slug = 'patia'));
select tests.remember('laundry', (SELECT id::text from public.service_categories where slug = 'laundry'));

select tests.login_as('olga');
select tests.remember('shop', public.create_shop('Olga Laundry', tests.val('patia')::int, 'Plot 12, Patia', array[tests.val('laundry')::smallint])::text);
select tests.logout();
select tests.login_as('pia');
select tests.remember('other', public.create_shop('Pia Press', tests.val('patia')::int, 'Lane 2, Patia', array[tests.val('laundry')::smallint])::text);
select tests.logout();
select tests.make_live(tests.val('shop')::uuid);

-- ------------------------------------------------------------ list
select tests.login_as('c1');
select tests.remember('t1', public.open_shop_chat(tests.val('shop')::uuid)::text);
select is((select count(*)::int from public.my_chat_threads()), 0, 'a chat with no message yet is not listed');
select is((select count(*)::int from public.my_chat_threads(null, tests.val('t1')::uuid)), 1, 'but it can be opened');
SELECT public.send_chat_message(tests.val('t1')::uuid, 'Do you starch cotton sarees?');
select results_eq($$select shop_name, last_body, last_sender_role, unread, is_open from public.my_chat_threads()$$,
  $$values ('Olga Laundry'::text, 'Do you starch cotton sarees?'::text, 'customer'::text, false, true)$$,
  'the customer sees the shop and their last message, not unread');
select throws_ok($$select * from public.my_chat_threads(tests.val('shop')::uuid)$$, '42501', null,
  'a customer cannot list the shop''s chats');
select tests.logout();

select tests.login_as('olga');
select results_eq($$select customer_name, unread from public.my_chat_threads(tests.val('shop')::uuid)$$,
  $$values ('Asha'::text, true)$$, 'the shop sees the customer''s name and an unread question');
SELECT public.send_chat_message(tests.val('t1')::uuid, 'Yes, Rs 20 extra per saree.');
select is((select unread from public.my_chat_threads(tests.val('shop')::uuid)), false, 'replying reads it');
SELECT public.set_chat_blocked(tests.val('t1')::uuid, true);
select results_eq($$select blocked_by_me, blocked_by_other from public.my_chat_threads(tests.val('shop')::uuid)$$,
  $$values (true, false)$$, 'the shop sees it blocked the chat');
select tests.logout();

-- Everything here shares one transaction time: the customer last read a minute ago.
UPDATE public.chat_threads set customer_read_at = now() - interval '1 minute' where id = tests.val('t1')::uuid;
UPDATE public.chat_messages set created_at = created_at - interval '1 second' where body = 'Do you starch cotton sarees?';
select tests.login_as('c1');
select results_eq($$select unread, blocked_by_me, blocked_by_other from public.my_chat_threads()$$,
  $$values (true, false, true)$$, 'the customer has an unread reply and sees the shop blocked');
SELECT public.mark_chat_read(tests.val('t1')::uuid);
select is((select unread from public.my_chat_threads()), false, 'reading clears unread');
select throws_like($$select public.send_chat_message(tests.val('t1')::uuid, 'Hello?')$$, '%blocked%', 'nobody writes in a blocked chat');
select tests.logout();

select tests.login_as('pia');
select throws_ok($$select * from public.my_chat_threads(tests.val('shop')::uuid)$$, '42501', null, 'another shop cannot list them');
select is((select count(*)::int from public.my_chat_threads()), 0, 'and has no customer chats of its own');
select tests.logout();
select tests.as_anon();
select throws_ok($$select * from public.my_chat_threads()$$, '42501', null, 'signed-out visitors get nothing');
select tests.logout();

-- ------------------------------------------------------------ reply rate
-- Four more customers ask; the shop answers three of them (and Asha's) within the hour.
DO $$
declare c text; t uuid;
begin
  foreach c in array array['c2', 'c3', 'c4', 'c5'] loop
    perform tests.login_as(c);
    t := public.open_shop_chat(tests.val('shop')::uuid);
    perform public.send_chat_message(t, 'Open on Sunday?');
    perform public.send_chat_message(t, 'And until when?');   -- same turn: one question
    perform tests.logout();
    perform tests.remember('t_' || c, t::text);
  end loop;
end $$;
UPDATE public.chat_messages set created_at = created_at + interval '1 minute' where body = 'And until when?';
UPDATE public.chat_messages set created_at = created_at - interval '2 days'
  where thread_id in (select id from public.chat_threads where partner_id = tests.val('shop')::uuid);
DO $$
declare c text;
begin
  foreach c in array array['c2', 'c3', 'c4'] loop
    perform tests.login_as('olga');
    perform public.send_chat_message(tests.val('t_' || c)::uuid, 'Yes, 9 to 1.');
    perform tests.logout();
  end loop;
end $$;
-- Their answers came 2 days later: move them to 30 minutes after the question.
UPDATE public.chat_messages m set created_at = q.created_at + interval '30 minutes'
  from (select thread_id, min(created_at) as created_at from public.chat_messages where sender_role = 'customer' group by thread_id) q
  where m.thread_id = q.thread_id and m.sender_role = 'shop' and m.thread_id <> tests.val('t1')::uuid;
SELECT private.refresh_partner_metrics();
select is((select reply_rate_pct from public.partners where id = tests.val('shop')::uuid)::int, 80,
  'five questions (two messages in a row are one), four answered within 24 h: 80 %');
select is((select reply_p50_minutes from public.partners where id = tests.val('shop')::uuid), null,
  'a typical reply time needs five answers');
select is((select reply_rate_pct from public.partners where id = tests.val('other')::uuid), null, 'a shop with no questions has no rate');

select * from finish();
rollback;
