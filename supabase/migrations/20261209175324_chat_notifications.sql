-- Section 5 step 1b: chat, notifications, push tokens, clean-up.
-- Rules (user, 2026-12-09; docs/sections/SECTION_5.md, answer 1):
--   - "Ask the shop" before booking: one thread per customer and shop.
--     One thread per order, open until 7 days after the order ends.
--   - Text and photos. Shop staff who can answer requests can chat; each
--     shop message carries the sender's EMP ID.
--   - Messages are kept 1 year. Either side can report a message; admins
--     read a chat only when a message in it is reported.
--   - Either side can block a thread: nobody can send until it is unblocked.
-- Notifications: one row per person per event, shown in the in-app list and
-- pushed (FCM) by an Edge Function (step 3). Non-urgent pushes wait for
-- 08:00 IST during quiet hours (21:00-08:00). Same event within 10 minutes
-- is not repeated. No phone numbers, measurements, addresses or message text
-- in notifications.
-- Every write is an RPC; tables are SELECT-only for the apps.

-- ---------------------------------------------------------------- chat tables
create table public.chat_threads (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  customer_id uuid not null references auth.users (id) on delete cascade,
  customer_name text not null check (length(btrim(customer_name)) between 1 and 80),  -- snapshot for the shop
  order_id uuid unique references public.orders (id) on delete cascade,              -- null = "Ask the shop"
  last_message_at timestamptz,
  customer_read_at timestamptz,
  shop_read_at timestamptz,
  customer_blocked_at timestamptz,
  shop_blocked_at timestamptz,
  created_at timestamptz not null default now()
);
create unique index chat_threads_ask_idx on public.chat_threads (partner_id, customer_id) where order_id is null;
create index chat_threads_customer_idx on public.chat_threads (customer_id, last_message_at desc);
create index chat_threads_partner_idx on public.chat_threads (partner_id, last_message_at desc);

create table public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.chat_threads (id) on delete cascade,
  sender_id uuid references auth.users (id) on delete set null,
  sender_role text not null check (sender_role in ('customer', 'shop')),
  employee_code text,                                   -- shop messages: who answered
  body text check (length(body) between 1 and 2000),
  photo_path text check (length(photo_path) <= 300),    -- chat-photos/<thread_id>/...
  created_at timestamptz not null default now(),
  check (body is not null or photo_path is not null)
);
create index chat_messages_thread_idx on public.chat_messages (thread_id, created_at);
create index chat_messages_sender_idx on public.chat_messages (sender_id, created_at);
create index chat_messages_created_idx on public.chat_messages (created_at);

create table public.chat_reports (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.chat_messages (id) on delete cascade,
  reporter_id uuid not null references auth.users (id) on delete cascade,
  reason text not null check (reason in ('abusive', 'spam', 'unsafe', 'other')),
  note text check (length(btrim(note)) between 1 and 500),
  status text not null default 'open' check (status in ('open', 'actioned', 'dismissed')),
  resolution_note text check (length(resolution_note) <= 500),
  reviewed_by uuid references auth.users (id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  unique (message_id, reporter_id),
  check (reason <> 'other' or note is not null),
  check ((status = 'open') = (reviewed_at is null))
);
create index chat_reports_reporter_idx on public.chat_reports (reporter_id);
create index chat_reports_reviewed_by_idx on public.chat_reports (reviewed_by);
create index chat_reports_status_idx on public.chat_reports (status, created_at);

-- ---------------------------------------------------------------- chat helpers
-- The caller's side in a thread: 'customer', 'shop' (can answer requests), or null.
create function private.chat_role(t public.chat_threads)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case when t.customer_id = (select auth.uid()) then 'customer'
              when private.has_shop_permission(t.partner_id, 'respond_requests') then 'shop' end;
$$;

-- Participants always; admins only when a message in the thread was reported.
create function private.can_see_thread(p_thread uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.chat_threads t
    where t.id = p_thread
      and (private.chat_role(t) is not null
           or (private.is_admin() and exists (
                 select 1 from public.chat_reports r join public.chat_messages m on m.id = r.message_id
                 where m.thread_id = t.id))));
$$;

-- Ask threads stay open; order threads close 7 days after the order ends.
create function private.chat_is_open(t public.chat_threads)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select t.order_id is null or exists (
    select 1 from public.orders o
    where o.id = t.order_id
      and (o.status not in ('completed', 'resolved', 'declined', 'expired', 'no_show', 'cancelled_by_customer',
                            'cancelled_by_partner', 'quote_declined', 'quote_expired', 'hold_declined',
                            'reservation_expired')
           or coalesce(o.completed_at, o.cancelled_at, o.updated_at) > now() - interval '7 days'));
$$;

-- ---------------------------------------------------------------- notifications
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  audience text not null check (audience in ('customer', 'shop')),   -- which app shows / receives it
  kind text not null check (kind ~ '^[a-z][a-z_]{2,39}$'),          -- the app's text template
  params jsonb not null default '{}' check (jsonb_typeof(params) = 'object'),
  order_id uuid references public.orders (id) on delete cascade,
  thread_id uuid references public.chat_threads (id) on delete cascade,
  partner_id uuid references public.partners (id) on delete cascade,
  dedupe_key text check (length(dedupe_key) <= 200),
  urgent boolean not null default false,
  read_at timestamptz,
  push_status text not null default 'queued' check (push_status in ('queued', 'sending', 'sent', 'failed', 'skipped')),
  push_after timestamptz not null default now(),
  push_attempts smallint not null default 0 check (push_attempts >= 0),
  pushed_at timestamptz,
  push_error text check (length(push_error) <= 500),
  created_at timestamptz not null default now()
);
comment on table public.notifications is
  'In-app list + push queue. params: codes, shop names, dates, amounts only: never phone, address, measurements or message text.';
create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index notifications_unread_idx on public.notifications (user_id) where read_at is null;
create index notifications_push_queue_idx on public.notifications (push_after) where push_status = 'queued';
create index notifications_dedupe_idx on public.notifications (user_id, dedupe_key, created_at) where dedupe_key is not null;
create index notifications_order_idx on public.notifications (order_id);
create index notifications_thread_idx on public.notifications (thread_id);
create index notifications_partner_idx on public.notifications (partner_id);

create table public.push_tokens (
  token text primary key check (length(token) between 20 and 4096),
  user_id uuid not null references auth.users (id) on delete cascade,
  app text not null check (app in ('customer', 'partner')),
  platform text not null check (platform in ('android', 'ios', 'web')),
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
create index push_tokens_user_idx on public.push_tokens (user_id, app);

-- Queues one notification. Returns its id, or null when the same
-- (person, dedupe key) was queued in the last 10 minutes.
create function private.notify(
  p_user uuid, p_audience text, p_kind text, p_params jsonb default '{}',
  p_order uuid default null, p_thread uuid default null, p_partner uuid default null,
  p_dedupe text default null, p_urgent boolean default false
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_local timestamp := now() at time zone 'Asia/Kolkata';
  v_after timestamptz := now();
  v_id uuid;
begin
  if p_user is null then
    return null;
  end if;
  if p_dedupe is not null and exists (
      select 1 from public.notifications
      where user_id = p_user and dedupe_key = p_dedupe and created_at > now() - interval '10 minutes') then
    return null;
  end if;
  if not p_urgent then
    if v_local::time >= '21:00' then
      v_after := ((v_local::date + 1) + time '08:00') at time zone 'Asia/Kolkata';
    elsif v_local::time < '08:00' then
      v_after := (v_local::date + time '08:00') at time zone 'Asia/Kolkata';
    end if;
  end if;
  insert into public.notifications (user_id, audience, kind, params, order_id, thread_id, partner_id,
                                    dedupe_key, urgent, push_after)
  values (p_user, p_audience, p_kind, coalesce(p_params, '{}'), p_order, p_thread, p_partner,
          p_dedupe, p_urgent, v_after)
  returning id into v_id;
  return v_id;
end;
$$;

-- Everyone at a shop who answers requests (owner, managers, staff).
create function private.notify_shop(
  p_partner uuid, p_kind text, p_params jsonb default '{}', p_order uuid default null,
  p_thread uuid default null, p_dedupe text default null, p_urgent boolean default false
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  m record;
  n integer := 0;
begin
  for m in select user_id from public.partner_members
           where partner_id = p_partner and status = 'active' and role in ('owner', 'manager', 'staff')
             and user_id is distinct from (select auth.uid()) loop
    if private.notify(m.user_id, 'shop', p_kind, p_params, p_order, p_thread, p_partner, p_dedupe, p_urgent) is not null then
      n := n + 1;
    end if;
  end loop;
  return n;
end;
$$;

-- ---------------------------------------------------------------- chat RPCs
-- Customer: "Ask the shop" (one thread per shop; verified mobile needed).
create function private.open_shop_chat(p_partner uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_name text;
  v_id uuid;
begin
  select display_name into v_name from public.profiles where id = v_user and phone is not null;
  if not found then
    raise exception 'verify your mobile number first' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.partners where id = p_partner and status = 'live') then
    raise exception 'this shop is not available' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.partner_members where partner_id = p_partner and user_id = v_user and status = 'active') then
    raise exception 'you work at this shop' using errcode = 'P0001';
  end if;
  insert into public.chat_threads (partner_id, customer_id, customer_name)
  values (p_partner, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'))
  on conflict (partner_id, customer_id) where order_id is null do nothing;
  select id into v_id from public.chat_threads where partner_id = p_partner and customer_id = v_user and order_id is null;
  return v_id;
end;
$$;

-- The order's chat (customer or shop staff who answer requests).
create function private.open_order_chat(p_order uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_id uuid;
begin
  perform private.require_user();
  select * into o from public.orders where id = p_order;
  if o.id is null or o.customer_id is null
     or not (o.customer_id = (select auth.uid()) or private.has_shop_permission(o.partner_id, 'respond_requests')) then
    raise exception 'unknown order' using errcode = 'P0001';
  end if;
  insert into public.chat_threads (partner_id, customer_id, customer_name, order_id)
  values (o.partner_id, o.customer_id, o.customer_name, o.id)
  on conflict (order_id) do nothing;
  select id into v_id from public.chat_threads where order_id = p_order;
  return v_id;
end;
$$;

create function private.send_chat_message(p_thread uuid, p_body text default null, p_photo_path text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  t public.chat_threads%rowtype;
  v_role text;
  v_body text := nullif(btrim(p_body), '');
  v_id uuid;
  v_shop text;
  v_code text;
begin
  select * into t from public.chat_threads where id = p_thread for update;
  v_role := case when t.id is not null then private.chat_role(t) end;
  if v_role is null then
    raise exception 'unknown chat' using errcode = 'P0001';
  end if;
  if not private.chat_is_open(t) then
    raise exception 'this chat has closed' using errcode = 'P0001';
  end if;
  if t.customer_blocked_at is not null or t.shop_blocked_at is not null then
    raise exception 'this chat is blocked' using errcode = 'P0001';
  end if;
  if v_body is null and p_photo_path is null then
    raise exception 'write a message or add a photo' using errcode = 'P0001';
  end if;
  if length(v_body) > 2000 then
    raise exception 'a message can be up to 2000 characters' using errcode = 'P0001';
  end if;
  if p_photo_path is not null and (private.path_uuid(p_photo_path) is distinct from t.id or not exists (
      select 1 from storage.objects
      where bucket_id = 'chat-photos' and name = p_photo_path
        and (owner_id = v_user::text or owner = v_user))) then
    raise exception 'photo not found' using errcode = 'P0001';
  end if;
  if (select count(*) from public.chat_messages
      where sender_id = v_user and created_at > now() - interval '1 minute') >= 20 then
    raise exception 'too many messages: wait a minute' using errcode = 'P0001';
  end if;

  insert into public.chat_messages (thread_id, sender_id, sender_role, employee_code, body, photo_path)
  values (t.id, v_user, v_role, case when v_role = 'shop' then private.my_employee_code(t.partner_id) end,
          v_body, p_photo_path)
  returning id into v_id;
  update public.chat_threads set
    last_message_at = now(),
    customer_read_at = case when v_role = 'customer' then now() else customer_read_at end,
    shop_read_at = case when v_role = 'shop' then now() else shop_read_at end
  where id = t.id;

  if v_role = 'customer' then
    select code into v_code from public.orders where id = t.order_id;
    perform private.notify_shop(t.partner_id, 'chat_message',
      jsonb_build_object('customer_name', t.customer_name, 'order_code', v_code), t.order_id, t.id,
      'chat:' || t.id);
  else
    select shop_name into v_shop from public.partners where id = t.partner_id;
    select code into v_code from public.orders where id = t.order_id;
    perform private.notify(t.customer_id, 'customer', 'chat_message',
      jsonb_build_object('shop_name', v_shop, 'order_code', v_code), t.order_id, t.id, t.partner_id,
      'chat:' || t.id);
  end if;
  return v_id;
end;
$$;

create function private.mark_chat_read(p_thread uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.chat_threads%rowtype;
  v_role text;
begin
  select * into t from public.chat_threads where id = p_thread;
  v_role := case when t.id is not null then private.chat_role(t) end;
  if v_role is null then
    raise exception 'unknown chat' using errcode = 'P0001';
  end if;
  update public.chat_threads set
    customer_read_at = case when v_role = 'customer' then now() else customer_read_at end,
    shop_read_at = case when v_role = 'shop' then now() else shop_read_at end
  where id = p_thread;
  update public.notifications set read_at = now()
  where user_id = (select auth.uid()) and thread_id = p_thread and read_at is null;
end;
$$;

-- Block or unblock a thread from your side.
create function private.set_chat_blocked(p_thread uuid, p_blocked boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.chat_threads%rowtype;
  v_role text;
begin
  select * into t from public.chat_threads where id = p_thread for update;
  v_role := case when t.id is not null then private.chat_role(t) end;
  if v_role is null then
    raise exception 'unknown chat' using errcode = 'P0001';
  end if;
  update public.chat_threads set
    customer_blocked_at = case when v_role = 'customer' then case when p_blocked then coalesce(customer_blocked_at, now()) end
                               else customer_blocked_at end,
    shop_blocked_at = case when v_role = 'shop' then case when p_blocked then coalesce(shop_blocked_at, now()) end
                           else shop_blocked_at end
  where id = p_thread;
end;
$$;

-- Report a message from the other side. Opens the chat to admins.
create function private.report_chat_message(p_message uuid, p_reason text, p_note text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  m public.chat_messages%rowtype;
  t public.chat_threads%rowtype;
  v_role text;
  v_id uuid;
begin
  select * into m from public.chat_messages where id = p_message;
  select * into t from public.chat_threads where id = m.thread_id;
  v_role := case when t.id is not null then private.chat_role(t) end;
  if v_role is null then
    raise exception 'unknown message' using errcode = 'P0001';
  end if;
  if m.sender_role = v_role then
    raise exception 'you can only report the other side''s messages' using errcode = 'P0001';
  end if;
  insert into public.chat_reports (message_id, reporter_id, reason, note)
  values (p_message, v_user, p_reason, nullif(btrim(p_note), ''))
  on conflict (message_id, reporter_id) do nothing
  returning id into v_id;
  if v_id is null then
    raise exception 'you have already reported this message' using errcode = 'P0001';
  end if;
  return v_id;
end;
$$;

-- ---------------------------------------------------------------- notification + push RPCs
-- Marks the given notifications read (all of the caller's when null).
create function private.mark_notifications_read(p_ids uuid[] default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  n integer;
begin
  update public.notifications set read_at = now()
  where user_id = private.require_user() and read_at is null and (p_ids is null or id = any (p_ids));
  get diagnostics n = row_count;
  return n;
end;
$$;

-- A device's FCM token. A token moves to whoever signs in on that device.
-- Keeps the 10 most recent tokens per person and app.
create function private.register_push_token(p_token text, p_app text, p_platform text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
begin
  insert into public.push_tokens (token, user_id, app, platform, last_seen_at)
  values (p_token, v_user, p_app, p_platform, clock_timestamp())
  on conflict (token) do update set user_id = excluded.user_id, app = excluded.app,
                                    platform = excluded.platform, last_seen_at = excluded.last_seen_at;
  delete from public.push_tokens
  where user_id = v_user and app = p_app
    and token not in (select token from public.push_tokens where user_id = v_user and app = p_app
                      order by last_seen_at desc limit 10);
end;
$$;

-- On sign-out.
create function private.unregister_push_token(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.push_tokens where token = p_token and user_id = (select auth.uid());
$$;

-- ---------------------------------------------------------------- RLS
alter table public.chat_threads enable row level security;
alter table public.chat_messages enable row level security;
alter table public.chat_reports enable row level security;
alter table public.notifications enable row level security;
alter table public.push_tokens enable row level security;

create policy "Chat threads: participants, or admins when reported" on public.chat_threads for select to authenticated
  using ((select private.can_see_thread(id)));
create policy "Chat messages follow the thread" on public.chat_messages for select to authenticated
  using ((select private.can_see_thread(thread_id)));
create policy "Own reports, or admins" on public.chat_reports for select to authenticated
  using (reporter_id = (select auth.uid()) or (select private.is_admin()));
create policy "Own notifications" on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy "Own push tokens" on public.push_tokens for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on table public.chat_threads, public.chat_messages, public.chat_reports, public.notifications,
  public.push_tokens from anon, authenticated;
grant select on table public.chat_threads, public.chat_messages, public.chat_reports, public.notifications,
  public.push_tokens to authenticated;

-- Live updates in the apps (Realtime respects the policies above).
alter publication supabase_realtime add table public.chat_threads, public.chat_messages, public.notifications;

-- ---------------------------------------------------------------- chat photos
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('chat-photos', 'chat-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp']);

create policy "Chat participants read chat photos" on storage.objects for select to authenticated
  using (bucket_id = 'chat-photos' and (select private.can_see_thread(private.path_uuid(name))));
create policy "Chat participants upload chat photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'chat-photos' and exists (
    select 1 from public.chat_threads t
    where t.id = private.path_uuid(name) and private.chat_role(t) is not null));

-- ---------------------------------------------------------------- clean-up
-- Files to delete from Storage (SQL cannot remove Storage files; a service
-- job empties this queue: the storage clean-up on the user's list).
create table private.storage_deletions (
  id bigint generated always as identity primary key,
  bucket text not null,
  path text not null,
  queued_at timestamptz not null default now()
);
alter table private.storage_deletions enable row level security;

-- Daily: chat messages after 1 year (photos queued for deletion), pickup
-- addresses 7 days after the order ends.
create function private.purge_expired_data()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  n_messages integer;
  n_addresses integer;
begin
  insert into private.storage_deletions (bucket, path)
  select 'chat-photos', photo_path from public.chat_messages
  where created_at < now() - interval '1 year' and photo_path is not null;
  delete from public.chat_messages where created_at < now() - interval '1 year';
  get diagnostics n_messages = row_count;
  update public.orders set pickup_address = null
  where pickup_address is not null
    and status in ('completed', 'resolved', 'declined', 'expired', 'no_show', 'cancelled_by_customer',
                   'cancelled_by_partner')
    and coalesce(completed_at, cancelled_at, updated_at) < now() - interval '7 days';
  get diagnostics n_addresses = row_count;
  return jsonb_build_object('chat_messages_deleted', n_messages, 'pickup_addresses_cleared', n_addresses);
end;
$$;
select cron.schedule('dwaartak-purge', '30 21 * * *', $$select private.purge_expired_data()$$);

-- ---------------------------------------------------------------- grants + wrappers
revoke execute on function private.notify(uuid, text, text, jsonb, uuid, uuid, uuid, text, boolean),
  private.notify_shop(uuid, text, jsonb, uuid, uuid, text, boolean),
  private.chat_is_open(public.chat_threads), private.purge_expired_data()
  from public, anon, authenticated;
-- Called by policies.
revoke execute on function private.chat_role(public.chat_threads), private.can_see_thread(uuid) from public, anon;
grant execute on function private.chat_role(public.chat_threads), private.can_see_thread(uuid) to authenticated;

create function public.open_shop_chat(p_partner uuid)
returns uuid language sql security invoker set search_path = ''
begin atomic select private.open_shop_chat(p_partner); end;

create function public.open_order_chat(p_order uuid)
returns uuid language sql security invoker set search_path = ''
begin atomic select private.open_order_chat(p_order); end;

create function public.send_chat_message(p_thread uuid, p_body text default null, p_photo_path text default null)
returns uuid language sql security invoker set search_path = ''
begin atomic select private.send_chat_message(p_thread, p_body, p_photo_path); end;

create function public.mark_chat_read(p_thread uuid)
returns void language sql security invoker set search_path = ''
begin atomic select private.mark_chat_read(p_thread); end;

create function public.set_chat_blocked(p_thread uuid, p_blocked boolean)
returns void language sql security invoker set search_path = ''
begin atomic select private.set_chat_blocked(p_thread, p_blocked); end;

create function public.report_chat_message(p_message uuid, p_reason text, p_note text default null)
returns uuid language sql security invoker set search_path = ''
begin atomic select private.report_chat_message(p_message, p_reason, p_note); end;

create function public.mark_notifications_read(p_ids uuid[] default null)
returns integer language sql security invoker set search_path = ''
begin atomic select private.mark_notifications_read(p_ids); end;

create function public.register_push_token(p_token text, p_app text, p_platform text)
returns void language sql security invoker set search_path = ''
begin atomic select private.register_push_token(p_token, p_app, p_platform); end;

create function public.unregister_push_token(p_token text)
returns void language sql security invoker set search_path = ''
begin atomic select private.unregister_push_token(p_token); end;

do $$
declare
  f text;
  impl text[] := array[
    'open_shop_chat(uuid)', 'open_order_chat(uuid)', 'send_chat_message(uuid, text, text)',
    'mark_chat_read(uuid)', 'set_chat_blocked(uuid, boolean)', 'report_chat_message(uuid, text, text)',
    'mark_notifications_read(uuid[])', 'register_push_token(text, text, text)', 'unregister_push_token(text)'];
begin
  foreach f in array impl loop
    execute format('revoke execute on function private.%s from public, anon', f);
    execute format('grant execute on function private.%s to authenticated', f);
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end;
$$;
