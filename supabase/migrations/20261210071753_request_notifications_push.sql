-- Section 5 step 3: requests reach the shop, answers reach the customer,
-- and the push queue is sent.
-- 1. orders_notify trigger: every request event queues in-app notifications
--    (private.notify, step 1): new request → everyone at the shop who answers
--    requests (urgent: the reply clock is running); accepted / declined /
--    expired / cancelled / received / ready → the other side. Params hold
--    codes and names only (order code, shop name), never phone, address or
--    notes.
-- 2. The push queue: claim_push_batch() hands due notifications with the
--    person's language and device tokens to the send-push Edge Function
--    (service role only); report_push() records the outcome, retries twice
--    with back-off, and forgets tokens Firebase says are gone.
-- 3. A cron job calls send-push every minute through pg_net. The function's
--    URL and shared secret live in Vault (set once per project, not in this
--    file); without them the job does nothing.

create extension if not exists pg_net;

-- ---------------------------------------------------------------- order events
create function private.notify_order_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_shop text;
  v_params jsonb;
  v_kind text;
begin
  if new.source <> 'app' then
    return null;
  end if;
  select shop_name into v_shop from public.partners where id = new.partner_id;
  v_params := jsonb_build_object('order_code', new.code, 'shop_name', v_shop);

  if tg_op = 'INSERT' then
    if new.status in ('requested', 'hold_requested') then
      perform private.notify_shop(new.partner_id, 'new_request', jsonb_build_object('order_code', new.code),
                                  new.id, null, 'request:' || new.id, true);
    end if;
    return null;
  end if;
  if new.status is not distinct from old.status then
    return null;
  end if;

  -- To the customer.
  v_kind := case new.status
    when 'accepted' then 'request_accepted'
    when 'declined' then 'request_declined'
    when 'expired' then 'request_expired'
    when 'cancelled_by_partner' then 'order_cancelled_by_shop'
    when 'received' then 'items_received'
    when 'ready' then 'order_ready'
  end;
  if v_kind is not null then
    perform private.notify(new.customer_id, 'customer', v_kind, v_params, new.id, null, new.partner_id,
                           v_kind || ':' || new.id, false);
  end if;

  -- To the shop.
  v_kind := case new.status
    when 'cancelled_by_customer' then 'request_cancelled'
    when 'expired' then 'request_missed'
  end;
  if v_kind is not null then
    perform private.notify_shop(new.partner_id, v_kind, jsonb_build_object('order_code', new.code),
                                new.id, null, v_kind || ':' || new.id, false);
  end if;
  return null;
end;
$$;
revoke execute on function private.notify_order_event() from public, anon, authenticated;

create trigger orders_notify after insert or update of status on public.orders
for each row execute function private.notify_order_event();

-- ---------------------------------------------------------------- push queue
-- Due notifications, claimed for sending ('sending'). A claim older than
-- 10 minutes (a crashed run) is claimed again. The app a token belongs to
-- follows the audience: customer → customer app, shop → partner app.
create function public.claim_push_batch(p_limit integer default 100)
returns table (id uuid, kind text, params jsonb, order_id uuid, thread_id uuid, urgent boolean,
               audience text, language text, tokens text[])
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
  with due as (
    select n.id from public.notifications n
    where (n.push_status = 'queued' and n.push_after <= now())
       or (n.push_status = 'sending' and n.pushed_at < now() - interval '10 minutes')
    order by n.urgent desc, n.push_after
    limit least(greatest(coalesce(p_limit, 100), 1), 500)
    for update skip locked
  ), claimed as (
    update public.notifications n
    set push_status = 'sending', push_attempts = n.push_attempts + 1, pushed_at = now()
    from due where n.id = due.id
    returning n.*
  )
  select c.id, c.kind, c.params, c.order_id, c.thread_id, c.urgent, c.audience,
         coalesce(pr.language, 'en'),
         coalesce((select array_agg(t.token order by t.last_seen_at desc) from public.push_tokens t
                   where t.user_id = c.user_id
                     and t.app = case c.audience when 'shop' then 'partner' else 'customer' end), '{}')
  from claimed c
  left join public.profiles pr on pr.id = c.user_id;
end;
$$;

-- p_results: [{"id": uuid, "status": "sent" | "failed" | "skipped", "error": text,
--              "dead_tokens": [token, ...]}]. A failure is retried twice
-- (after 1 and 5 minutes), then left as failed.
create function public.report_push(p_results jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r jsonb;
  n integer := 0;
begin
  if jsonb_typeof(p_results) <> 'array' then
    raise exception 'results must be an array' using errcode = 'P0001';
  end if;
  for r in select * from jsonb_array_elements(p_results) loop
    update public.notifications
    set push_status = case
          when r ->> 'status' in ('sent', 'skipped') then r ->> 'status'
          when push_attempts >= 3 then 'failed'
          else 'queued' end,
        push_after = case when r ->> 'status' = 'failed' and push_attempts < 3
                          then now() + case push_attempts when 1 then interval '1 minute' else interval '5 minutes' end
                          else push_after end,
        pushed_at = case when r ->> 'status' = 'sent' then now() else pushed_at end,
        push_error = left(r ->> 'error', 500)
    where id = (r ->> 'id')::uuid and push_status = 'sending';
    if found then n := n + 1; end if;
    delete from public.push_tokens
    where token in (select jsonb_array_elements_text(coalesce(r -> 'dead_tokens', '[]')));
  end loop;
  return n;
end;
$$;

revoke execute on function public.claim_push_batch(integer), public.report_push(jsonb) from public, anon, authenticated;
grant execute on function public.claim_push_batch(integer), public.report_push(jsonb) to service_role;

-- ---------------------------------------------------------------- schedule
-- Reads the URL and secret from Vault at run time; missing = nothing sent.
create function private.kick_push()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text := (select decrypted_secret from vault.decrypted_secrets where name = 'send_push_url');
  v_secret text := (select decrypted_secret from vault.decrypted_secrets where name = 'send_push_secret');
begin
  if v_url is null or v_secret is null then
    return;
  end if;
  if not exists (select 1 from public.notifications
                 where (push_status = 'queued' and push_after <= now())
                    or (push_status = 'sending' and pushed_at < now() - interval '10 minutes')) then
    return;
  end if;
  perform net.http_post(url := v_url, body := '{}'::jsonb,
                        headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', v_secret),
                        timeout_milliseconds := 30000);
end;
$$;
revoke execute on function private.kick_push() from public, anon, authenticated;

select cron.schedule('dwaartak-push', '* * * * *', $$select private.kick_push()$$);
