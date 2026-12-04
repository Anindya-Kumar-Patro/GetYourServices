-- Reviews, analytics events, account deletion (Section 2, step 7).

create type public.review_status as enum ('published', 'flagged', 'hidden');

-- ---------------------------------------------------------------- reviews
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders (id) on delete cascade,
  customer_id uuid references auth.users (id) on delete set null,   -- kept, anonymised, if the account is deleted
  partner_id uuid not null references public.partners (id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  body text check (length(body) <= 1000),
  photos text[] not null default '{}' check (cardinality(photos) <= 5),   -- review-photos/<customer_id>/...
  reviewer_name text not null,       -- first name snapshot shown publicly
  partner_reply text check (length(btrim(partner_reply)) between 1 and 1000),
  reply_at timestamptz,
  reply_by uuid references auth.users (id) on delete set null,
  status public.review_status not null default 'published',
  flag_reason text check (length(flag_reason) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index reviews_partner_idx on public.reviews (partner_id, status, created_at desc);
create index reviews_customer_idx on public.reviews (customer_id);
create index reviews_reply_by_idx on public.reviews (reply_by);
create trigger reviews_touch before update on public.reviews
for each row execute function private.touch_updated_at();

alter table public.reviews enable row level security;
create policy "Anon reads visible reviews of live shops" on public.reviews for select to anon
  using (status <> 'hidden' and (select private.is_live_shop(partner_id)));
create policy "Reviews: visible ones, own, own shop's, or admin" on public.reviews for select to authenticated
  using ((status <> 'hidden' and (select private.is_live_shop(partner_id)))
         or customer_id = (select auth.uid())
         or (select private.has_shop_permission(partner_id, 'view_shop'))
         or (select private.is_admin()));
revoke all on table public.reviews from anon, authenticated;
grant select on table public.reviews to anon, authenticated;

-- Customer reviews a completed order once, within 30 days.
create function private.submit_review(p_order uuid, p_rating smallint, p_body text default null, p_photos text[] default '{}')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  o public.orders%rowtype;
  v_name text;
  v_id uuid;
begin
  select * into o from public.orders where id = p_order and customer_id = v_user;
  if o.id is null or o.status <> 'completed' then
    raise exception 'you can review an order once it is completed' using errcode = 'P0001';
  end if;
  if o.completed_at < now() - interval '30 days' then
    raise exception 'reviews close 30 days after completion' using errcode = 'P0001';
  end if;
  if exists (select 1 from unnest(coalesce(p_photos, '{}')) ph where ph !~ ('^' || v_user::text || '/')) then
    raise exception 'photos must be your own uploads' using errcode = 'P0001';
  end if;
  select coalesce(nullif(split_part(btrim(display_name), ' ', 1), ''), 'Customer') into v_name
  from public.profiles where id = v_user;
  insert into public.reviews (order_id, customer_id, partner_id, rating, body, photos, reviewer_name)
  values (o.id, v_user, o.partner_id, p_rating, nullif(btrim(p_body), ''), coalesce(p_photos, '{}'), v_name)
  returning id into v_id;
  return v_id;
exception when unique_violation then
  raise exception 'this order already has a review' using errcode = 'P0001';
end;
$$;

-- Owner or manager replies publicly, once.
create function private.reply_to_review(p_review uuid, p_reply text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.reviews%rowtype;
begin
  select * into r from public.reviews where id = p_review for update;
  perform private.require_perm(r.partner_id, 'edit_profile');
  if r.partner_reply is not null then
    raise exception 'you have already replied' using errcode = 'P0001';
  end if;
  update public.reviews set partner_reply = btrim(p_reply), reply_at = now(), reply_by = (select auth.uid())
  where id = p_review;
end;
$$;

-- The shop reports an abusive review; it stays visible until admin decides.
create function private.flag_review(p_review uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.reviews%rowtype;
begin
  select * into r from public.reviews where id = p_review for update;
  perform private.require_perm(r.partner_id, 'edit_profile');
  if coalesce(length(btrim(p_reason)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  update public.reviews set status = 'flagged', flag_reason = p_reason where id = p_review and status = 'published';
end;
$$;

create function private.admin_moderate_review(p_review uuid, p_status public.review_status, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  if coalesce(length(btrim(p_reason)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  update public.reviews set status = p_status where id = p_review;
  perform private.audit('review_moderated', 'reviews', p_review::text, null, jsonb_build_object('status', p_status), p_reason);
end;
$$;

-- ---------------------------------------------------------------- analytics
-- Spec §18 events. Props are allow-listed keys with short scalar values, so
-- free text, phone numbers and measurements cannot get in.
create function private.is_safe_props(j jsonb)
returns boolean
language sql
immutable
security invoker
set search_path = ''
as $$
  select jsonb_typeof(j) = 'object'
    and not exists (
      select 1 from jsonb_each(j) e
      where e.key not in ('group', 'flow', 'filters', 'step', 'reason', 'language', 'screen', 'count',
                          'query_length', 'source', 'partner_id', 'order_id', 'rating', 'result', 'app_version')
         or jsonb_typeof(e.value) not in ('string', 'number', 'boolean', 'array')
         or (jsonb_typeof(e.value) = 'string' and (length(e.value #>> '{}') > 40 or (e.value #>> '{}') ~ '[0-9]{6,}'))
         or (jsonb_typeof(e.value) = 'array' and (jsonb_array_length(e.value) > 10
             or exists (select 1 from jsonb_array_elements(e.value) a
                        where jsonb_typeof(a) <> 'string' or length(a #>> '{}') > 30)))
    );
$$;

create table public.analytics_events (
  id bigint generated always as identity primary key,
  user_id uuid default auth.uid() references auth.users (id) on delete set null,
  app text not null check (app in ('customer', 'partner', 'admin')),
  name text not null check (name in (
    'app_open', 'search', 'partner_view', 'booking_started', 'booking_step', 'booking_submitted',
    'quote_viewed', 'quote_accepted', 'quote_declined', 'order_completed', 'review_submitted', 'cancel',
    'dispute_opened', 'notification_opened', 'language_changed')),
  props jsonb not null default '{}' check (private.is_safe_props(props)),
  created_at timestamptz not null default now()
);
create index analytics_events_name_created_idx on public.analytics_events (name, created_at desc);
create index analytics_events_user_idx on public.analytics_events (user_id);

alter table public.analytics_events enable row level security;
create policy "Anon logs anonymous events" on public.analytics_events for insert to anon
  with check (user_id is null);
create policy "Users log their own events" on public.analytics_events for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "Admins read events" on public.analytics_events for select to authenticated
  using ((select private.is_admin()));
revoke all on table public.analytics_events from anon, authenticated;
grant insert (app, name, props) on table public.analytics_events to anon;
grant insert (user_id, app, name, props) on table public.analytics_events to authenticated;
grant select on table public.analytics_events to authenticated;

-- ---------------------------------------------------------------- account deletion
-- Play Store requires in-app deletion; DPDP gives the right to erasure.
-- Requested in the app, carried out by the timer job after a 24 h grace
-- period (the user can cancel). Blocked while the person has open orders,
-- or owns a shop that is not closed.
create table public.account_deletions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  requested_at timestamptz not null default now(),
  execute_after timestamptz not null default now() + interval '24 hours'
);

alter table public.account_deletions enable row level security;
create policy "Users see their own deletion request; admins all" on public.account_deletions for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));
revoke all on table public.account_deletions from anon, authenticated;
grant select on table public.account_deletions to authenticated;

-- Why this account cannot be deleted now (null = it can).
create function private.deletion_blocker(p_user uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (select 1 from public.orders o where o.customer_id = p_user
                 and o.status not in ('completed', 'declined', 'expired', 'quote_declined', 'quote_expired', 'no_show',
                                      'hold_declined', 'reservation_expired', 'cancelled_by_customer', 'cancelled_by_partner'))
      then 'You have orders in progress. Finish or cancel them first.'
    when exists (select 1 from public.partner_members m join public.partners p on p.id = m.partner_id
                 where m.user_id = p_user and m.role = 'owner' and m.status = 'active' and p.status <> 'closed')
      then 'You own a shop. Close it or transfer it first (contact support).'
  end;
$$;

create function private.request_account_deletion()
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_block text := private.deletion_blocker(v_user);
  v_when timestamptz;
begin
  if v_block is not null then
    raise exception '%', v_block using errcode = 'P0001';
  end if;
  insert into public.account_deletions (user_id) values (v_user)
  on conflict (user_id) do update set requested_at = excluded.requested_at
  returning execute_after into v_when;
  return v_when;
end;
$$;

create function private.cancel_account_deletion()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.account_deletions where user_id = (select auth.uid());
$$;

-- Run by the timer job: deletes accounts whose grace period has passed and
-- that are still not blocked. auth.users cascade removes profile, family,
-- measurements, consents, memberships; orders and reviews keep their rows
-- with the person removed (customer_id set null).
create function private.process_account_deletions()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  d record;
  n integer := 0;
begin
  for d in select user_id from public.account_deletions where execute_after <= now() for update skip locked loop
    if private.deletion_blocker(d.user_id) is null then
      update public.reviews set reviewer_name = 'Former customer' where customer_id = d.user_id;
      delete from auth.users where id = d.user_id;
      n := n + 1;
    end if;
  end loop;
  return n;
end;
$$;
revoke execute on function private.deletion_blocker(uuid), private.process_account_deletions() from public, anon, authenticated;

-- ---------------------------------------------------------------- API wrappers
create function public.submit_review(p_order uuid, p_rating smallint, p_body text default null, p_photos text[] default '{}')
returns uuid language sql security invoker set search_path = ''
begin atomic select private.submit_review(p_order, p_rating, p_body, p_photos); end;
create function public.reply_to_review(p_review uuid, p_reply text)
returns void language sql security invoker set search_path = ''
begin atomic select private.reply_to_review(p_review, p_reply); end;
create function public.flag_review(p_review uuid, p_reason text)
returns void language sql security invoker set search_path = ''
begin atomic select private.flag_review(p_review, p_reason); end;
create function public.admin_moderate_review(p_review uuid, p_status public.review_status, p_reason text)
returns void language sql security invoker set search_path = ''
begin atomic select private.admin_moderate_review(p_review, p_status, p_reason); end;
create function public.request_account_deletion()
returns timestamptz language sql security invoker set search_path = ''
begin atomic select private.request_account_deletion(); end;
create function public.cancel_account_deletion()
returns void language sql security invoker set search_path = ''
begin atomic select private.cancel_account_deletion(); end;

do $$
declare
  f text;
begin
  foreach f in array array[
    'submit_review(uuid, smallint, text, text[])', 'reply_to_review(uuid, text)', 'flag_review(uuid, text)',
    'admin_moderate_review(uuid, public.review_status, text)', 'request_account_deletion()', 'cancel_account_deletion()'
  ] loop
    execute format('revoke execute on function private.%s from public, anon', f);
    execute format('grant execute on function private.%s to authenticated', f);
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end;
$$;
