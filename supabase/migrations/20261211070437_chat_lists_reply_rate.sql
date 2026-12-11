-- Section 5 step 4: chat lists and "Ask the shop" in the reply rate.
-- 1. my_chat_threads(p_partner, p_thread): the customer's chats (p_partner
--    null) or a shop's chats (staff who answer requests), newest first, with
--    the other side's name, order code, the last message (text or "photo"),
--    unread, who blocked, and whether the chat is still open. Threads with
--    no message yet are left out of the list but returned for p_thread.
-- 2. refresh_partner_metrics(): questions asked through "Ask the shop"
--    count toward the shop's reply rate and typical reply time (user,
--    2026-12-09), next to booking requests.

create function private.my_chat_threads(p_partner uuid default null, p_thread uuid default null)
returns table (id uuid, partner_id uuid, shop_name text, customer_name text, order_id uuid, order_code text,
               last_message_at timestamptz, last_body text, last_has_photo boolean, last_sender_role text,
               unread boolean, blocked_by_me boolean, blocked_by_other boolean, is_open boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_shop boolean := p_partner is not null;
begin
  if v_shop then
    perform private.require_perm(p_partner, 'respond_requests');
  end if;
  return query
  select t.id, t.partner_id, p.shop_name, t.customer_name, t.order_id, o.code,
         t.last_message_at, left(lm.body, 140), lm.photo_path is not null, lm.sender_role,
         lm.id is not null and lm.sender_role = case when v_shop then 'customer' else 'shop' end
           and lm.created_at > coalesce(case when v_shop then t.shop_read_at else t.customer_read_at end, '-infinity'),
         (case when v_shop then t.shop_blocked_at else t.customer_blocked_at end) is not null,
         (case when v_shop then t.customer_blocked_at else t.shop_blocked_at end) is not null,
         private.chat_is_open(t)
  from public.chat_threads t
  join public.partners p on p.id = t.partner_id
  left join public.orders o on o.id = t.order_id
  left join lateral (select m.id, m.body, m.photo_path, m.sender_role, m.created_at from public.chat_messages m
                     where m.thread_id = t.id order by m.created_at desc limit 1) lm on true
  where (case when v_shop then t.partner_id = p_partner else t.customer_id = v_user end)
    and (p_thread is null or t.id = p_thread)
    and (p_thread is not null or t.last_message_at is not null)
  order by t.last_message_at desc nulls last, t.created_at desc
  limit 200;
end;
$$;
revoke execute on function private.my_chat_threads(uuid, uuid) from public, anon;
grant execute on function private.my_chat_threads(uuid, uuid) to authenticated;

create function public.my_chat_threads(p_partner uuid default null, p_thread uuid default null)
returns table (id uuid, partner_id uuid, shop_name text, customer_name text, order_id uuid, order_code text,
               last_message_at timestamptz, last_body text, last_has_photo boolean, last_sender_role text,
               unread boolean, blocked_by_me boolean, blocked_by_other boolean, is_open boolean)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select * from private.my_chat_threads(p_partner, p_thread);
end;
revoke execute on function public.my_chat_threads(uuid, uuid) from public, anon;
grant execute on function public.my_chat_threads(uuid, uuid) to authenticated;

create or replace function private.refresh_partner_metrics()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  n integer;
begin
  with req as (
    select o.id, o.partner_id, o.created_at,
      (select min(e.created_at) from public.order_events e
       where e.order_id = o.id and e.actor_role = 'shop'
         and e.from_status in ('requested', 'hold_requested')
         and e.to_status in ('accepted', 'declined', 'reserved', 'hold_declined')) as answered_at,
      exists (select 1 from public.order_events e
              where e.order_id = o.id and e.from_status in ('requested', 'hold_requested')
                and e.to_status = 'cancelled_by_customer') as withdrawn,
      o.status in ('requested', 'hold_requested') as pending
    from public.orders o
    where o.created_at > now() - interval '30 days'
      and exists (select 1 from public.order_events e where e.order_id = o.id and e.kind = 'created'
                  and e.to_status in ('requested', 'hold_requested'))
    union all
    -- "Ask the shop" questions: a customer message that starts a turn (the
    -- first since the shop last wrote). Answered = a shop message within
    -- 24 hours; still waiting (under 24 h, unanswered) is not counted yet.
    select q.id, q.partner_id, q.created_at, q.answered_at, false,
           q.answered_at is null and q.created_at > now() - interval '24 hours'
    from (
      select m.id, t.partner_id, m.created_at,
        (select min(r.created_at) from public.chat_messages r
         where r.thread_id = m.thread_id and r.sender_role = 'shop'
           and r.created_at > m.created_at and r.created_at <= m.created_at + interval '24 hours') as answered_at
      from public.chat_messages m
      join public.chat_threads t on t.id = m.thread_id
      where t.order_id is null and m.sender_role = 'customer' and m.created_at > now() - interval '30 days'
        and not exists (
          select 1 from public.chat_messages p
          where p.thread_id = m.thread_id and p.sender_role = 'customer' and p.created_at < m.created_at
            and p.created_at > coalesce((select max(s.created_at) from public.chat_messages s
                                         where s.thread_id = m.thread_id and s.sender_role = 'shop'
                                           and s.created_at < m.created_at), '-infinity'))
    ) q
  ),
  reply as (
    select partner_id,
      count(*) filter (where (not withdrawn and not pending) or answered_at is not null) as total,
      count(*) filter (where answered_at is not null) as answered,
      percentile_cont(0.5) within group (order by extract(epoch from answered_at - created_at) / 60)
        filter (where answered_at is not null) as p50
    from req group by partner_id
  ),
  ontime as (
    select partner_id, count(*) as total,
      count(*) filter (where (delivered_at at time zone 'Asia/Kolkata')::date <= promised_ready_date) as on_time
    from public.orders
    where completed_at > now() - interval '90 days' and delivered_at is not null and promised_ready_date is not null
    group by partner_id
  ),
  rating as (
    select partner_id, round(avg(rating)::numeric, 1) as avg, count(*) as total
    from public.reviews where status <> 'hidden' group by partner_id
  )
  update public.partners p set
    reply_rate_pct = case when coalesce(reply.total, 0) >= 5 then round(100.0 * reply.answered / reply.total) end,
    reply_p50_minutes = case when coalesce(reply.answered, 0) >= 5 then round(reply.p50) end,
    on_time_pct = case when coalesce(ontime.total, 0) >= 5 then round(100.0 * ontime.on_time / ontime.total) end,
    rating_avg = rating.avg,
    rating_count = coalesce(rating.total, 0),
    metrics_updated_at = now()
  from public.partners p2
  left join reply on reply.partner_id = p2.id
  left join ontime on ontime.partner_id = p2.id
  left join rating on rating.partner_id = p2.id
  where p.id = p2.id;
  get diagnostics n = row_count;
  return n;
end;
$$;
