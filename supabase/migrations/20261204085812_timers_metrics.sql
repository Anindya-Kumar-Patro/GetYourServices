-- Timers and shop metrics (Section 2, step 8).
--   private.run_timers()            every 5 minutes (pg_cron)
--   private.refresh_partner_metrics() every night 02:30 IST (21:00 UTC)
-- Jobs run with no signed-in user, so every move is recorded as "system"
-- and still goes through the transition rules.

create extension if not exists pg_cron;

-- Moves one order as the system, if the rules allow it. Returns true if moved.
create function private.system_move(p_order uuid, p_to public.order_status, p_note text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order for update skip locked;
  if o.id is null or not exists (select 1 from private.order_transitions t
      where t.flow = o.flow_type and t.from_status = o.status and t.to_status = p_to and t.actor = 'system') then
    return false;
  end if;
  perform private.apply_transition(p_order, p_to, 'system', p_note);
  return true;
end;
$$;

create function private.run_timers()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  cfg public.app_config%rowtype;
  r record;
  n_requests int := 0; n_holds int := 0; n_quotes int := 0; n_tokens int := 0;
  n_reserved int := 0; n_completed int := 0; n_no_show int := 0; n_deleted int := 0;
begin
  select * into cfg from public.app_config where id = 1;

  -- Requests the shop did not answer in time (customer sees alternatives).
  for r in select id from public.orders where status = 'requested' and respond_by < now() loop
    if private.system_move(r.id, 'expired', 'no reply in time') then n_requests := n_requests + 1; end if;
  end loop;
  -- No-payment holds the shop did not confirm.
  for r in select id from public.orders where status = 'hold_requested' and respond_by < now() loop
    if private.system_move(r.id, 'reservation_expired', 'shop did not confirm the hold in time') then n_holds := n_holds + 1; end if;
  end loop;
  -- Quotes past their validity.
  update public.quotes set status = 'expired' where status = 'sent' and valid_until < now();
  for r in select o.id from public.orders o
           where o.status = 'quoted'
             and not exists (select 1 from public.quotes q where q.order_id = o.id and q.status = 'sent') loop
    if private.system_move(r.id, 'quote_expired', 'quote not answered in time') then n_quotes := n_quotes + 1; end if;
  end loop;
  -- Tokens not paid in time, and reservations past their visit slot.
  for r in select id from public.orders where status = 'awaiting_token' and hold_expires_at < now() loop
    if private.system_move(r.id, 'reservation_expired', 'token not received in time') then n_tokens := n_tokens + 1; end if;
  end loop;
  for r in select id from public.orders where status = 'reserved' and hold_expires_at < now() loop
    if private.system_move(r.id, 'reservation_expired', 'not collected in the chosen slot') then n_reserved := n_reserved + 1; end if;
  end loop;
  -- Delivered with no dispute, and collected stock: complete.
  for r in select id from public.orders
           where (status = 'delivered' and delivered_at < now() - make_interval(hours => cfg.auto_complete_hours))
              or status = 'collected' loop
    if private.system_move(r.id, 'completed', null) then n_completed := n_completed + 1; end if;
  end loop;
  -- Quick jobs never dropped off: a day after the chosen slot.
  for r in select id from public.orders
           where flow_type = 'quick_job' and status = 'accepted' and slot_end < now() - interval '24 hours'
             and final_approval_requested_at is null loop
    if private.system_move(r.id, 'no_show', 'not dropped off within a day of the slot') then n_no_show := n_no_show + 1; end if;
  end loop;

  n_deleted := private.process_account_deletions();

  return jsonb_build_object('requests_expired', n_requests, 'holds_expired', n_holds, 'quotes_expired', n_quotes,
    'tokens_expired', n_tokens, 'reservations_expired', n_reserved, 'completed', n_completed,
    'no_show', n_no_show, 'accounts_deleted', n_deleted);
end;
$$;

-- Reply rate (30 days): requests the shop answered before they expired, out
-- of all requests (left out: requests still waiting for an answer, and ones
-- the customer withdrew before any answer). Typical reply time = median minutes. On-time % (90 days): delivered
-- on or before the ORIGINAL promised date. Shown only from 5 data points.
create function private.refresh_partner_metrics()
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

revoke execute on function private.system_move(uuid, public.order_status, text), private.run_timers(),
  private.refresh_partner_metrics() from public, anon, authenticated;

select cron.schedule('dwaartak-timers', '*/5 * * * *', $$select private.run_timers()$$);
select cron.schedule('dwaartak-metrics', '0 21 * * *', $$select private.refresh_partner_metrics()$$);
