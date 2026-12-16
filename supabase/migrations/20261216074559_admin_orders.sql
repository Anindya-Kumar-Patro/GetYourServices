-- Section 5 step 8: the admin website for orders.
--   admin_dashboard()      adds orders today / this month / active, open
--                          problem reports and reported chats.
--   admin_orders()         search by order code, shop, customer name or
--                          mobile; filter active / done / problem.
--   admin_issues()         customers' problem reports (step 6);
--   admin_update_issue()   being looked at / resolved with an answer the
--                          customer reads. Resolving a report on an order
--                          that is on hold (disputed after collection)
--                          completes the order: disputed → resolved →
--                          completed, so the commission is recorded.
--   admin_chat_reports()   reported messages with the chat they belong to
--                          (admins can read a chat only once reported);
--   admin_resolve_chat_report()  actioned / dismissed / re-open.
--   admin_set_discount()   a shop's app-booking discount, with a reason.
--   admin_commission()     per shop for a month; admin_shop_commission()
--                          per month for one shop.
-- Super admin with MFA only; every change needs a reason and is audited.

-- ---------------------------------------------------------------- dashboard
drop function public.admin_dashboard();
drop function private.admin_dashboard();

create function private.admin_dashboard()
returns table (
  shops_waiting integer, shops_draft integer, shops_live integer, shops_suspended integer, shops_rejected integer,
  review_requests integer, documents_pending integer, reports_open integer,
  customers integer, shop_people integer, new_people_7d integer,
  orders_today integer, orders_month integer, orders_active integer, issues_open integer, chat_reports_open integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  perform private.require_super_admin();
  return query select
    (select count(*)::int from public.partners where status in ('submitted', 'under_review')),
    (select count(*)::int from public.partners where status = 'draft'),
    (select count(*)::int from public.partners where status = 'live'),
    (select count(*)::int from public.partners where status = 'suspended'),
    (select count(*)::int from public.partners where status = 'rejected'),
    (select count(*)::int from public.partners where status = 'live' and review_requested_at is not null),
    (select count(*)::int from public.partner_documents where status = 'pending'),
    (select count(*)::int from public.shop_reports where status = 'open'),
    (select count(*)::int from public.profiles p
       where not exists (select 1 from public.partner_members m where m.user_id = p.id)
         and not exists (select 1 from public.platform_admins a where a.user_id = p.id)),
    (select count(distinct user_id)::int from public.partner_members where status <> 'removed'),
    (select count(*)::int from public.profiles where created_at > now() - interval '7 days'),
    (select count(*)::int from public.orders where (created_at at time zone 'Asia/Kolkata')::date = v_today),
    (select count(*)::int from public.orders
       where (created_at at time zone 'Asia/Kolkata')::date >= date_trunc('month', v_today)::date),
    (select count(*)::int from public.orders
       where status in ('requested', 'accepted', 'received', 'in_progress', 'ready', 'delivered', 'disputed')),
    (select count(*)::int from public.order_issues where status <> 'resolved'),
    (select count(*)::int from public.chat_reports where status = 'open');
end;
$$;

-- ---------------------------------------------------------------- orders
-- p_filter: null (all), 'active', 'done', 'problem' (open report or disputed).
create function private.admin_orders(p_query text default null, p_filter text default null, p_limit integer default 200)
returns table (
  order_id uuid, code text, status public.order_status, partner_id uuid, shop_name text,
  customer_name text, customer_phone text, total_paise bigint, created_at timestamptz, problem boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  q text := nullif(btrim(p_query), '');
  digits text := regexp_replace(coalesce(p_query, ''), '\D', '', 'g');
begin
  perform private.require_super_admin();
  return query
  select o.id, o.code, o.status, o.partner_id, p.shop_name, o.customer_name, pr.phone,
         (private.bill_of(o) ->> 'total_paise')::bigint, o.created_at,
         o.status = 'disputed' or exists (select 1 from public.order_issues i where i.order_id = o.id and i.status <> 'resolved')
  from public.orders o
  join public.partners p on p.id = o.partner_id
  left join public.profiles pr on pr.id = o.customer_id
  where (q is null
         or o.code ilike '%' || q || '%'
         or p.shop_name ilike '%' || q || '%'
         or o.customer_name ilike '%' || q || '%'
         or (length(digits) >= 4 and pr.phone like '%' || digits || '%'))
    and (p_filter is null
         or (p_filter = 'active' and o.status in ('requested', 'accepted', 'received', 'in_progress', 'ready', 'delivered'))
         or (p_filter = 'done' and o.status not in ('requested', 'accepted', 'received', 'in_progress', 'ready', 'delivered', 'disputed'))
         or (p_filter = 'problem' and (o.status = 'disputed' or exists (
               select 1 from public.order_issues i where i.order_id = o.id and i.status <> 'resolved'))))
  order by o.created_at desc
  limit least(greatest(coalesce(p_limit, 200), 1), 500);
end;
$$;

-- ---------------------------------------------------------------- problem reports
create function private.admin_issues(p_open_only boolean default true)
returns table (
  issue_id uuid, order_id uuid, order_code text, order_status public.order_status, partner_id uuid, shop_name text,
  customer_name text, reason text, note text, photo_paths text[], status text, resolution_note text,
  created_at timestamptz, resolved_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  return query
  select i.id, o.id, o.code, o.status, p.id, p.shop_name, o.customer_name, i.reason, i.note, i.photo_paths,
         i.status, i.resolution_note, i.created_at, i.resolved_at
  from public.order_issues i
  join public.orders o on o.id = i.order_id
  join public.partners p on p.id = i.partner_id
  where not coalesce(p_open_only, true) or i.status <> 'resolved'
  order by (i.status = 'resolved'), i.created_at
  limit 300;
end;
$$;

create function private.admin_update_issue(p_issue uuid, p_status text, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  i public.order_issues%rowtype;
  o public.orders%rowtype;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_note);
  if p_status not in ('open', 'in_review', 'resolved') then
    raise exception 'status is open, in_review or resolved' using errcode = '22023';
  end if;
  select * into i from public.order_issues where id = p_issue for update;
  if i.id is null then
    raise exception 'unknown report' using errcode = 'P0001';
  end if;
  update public.order_issues set
    status = p_status,
    resolution_note = case when p_status = 'resolved' then left(btrim(p_note), 1000) else resolution_note end,
    resolved_by = case when p_status = 'resolved' then (select auth.uid()) end,
    resolved_at = case when p_status = 'resolved' then now() end
  where id = p_issue;
  -- An order on hold after collection is closed with the report.
  select * into o from public.orders where id = i.order_id for update;
  if p_status = 'resolved' and o.status = 'disputed' then
    perform private.apply_transition(o.id, 'resolved', 'admin', left(btrim(p_note), 500));
    perform private.apply_transition(o.id, 'completed', 'admin', null);
  end if;
  perform private.audit('admin_update_issue', 'order_issues', p_issue::text,
    jsonb_build_object('status', i.status, 'order_status', o.status),
    jsonb_build_object('status', p_status), btrim(p_note));
end;
$$;

-- ---------------------------------------------------------------- reported chats
create function private.admin_chat_reports(p_open_only boolean default true)
returns table (
  report_id uuid, reason text, note text, status text, resolution_note text, created_at timestamptz,
  message_id uuid, message_body text, message_photo text, sender_role text, employee_code text,
  thread_id uuid, partner_id uuid, shop_name text, customer_name text, order_code text, reporter_role text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  return query
  select r.id, r.reason, r.note, r.status, r.resolution_note, r.created_at,
         m.id, m.body, m.photo_path, m.sender_role, m.employee_code,
         t.id, t.partner_id, p.shop_name, t.customer_name, o.code,
         case when r.reporter_id = t.customer_id then 'customer' else 'shop' end
  from public.chat_reports r
  join public.chat_messages m on m.id = r.message_id
  join public.chat_threads t on t.id = m.thread_id
  join public.partners p on p.id = t.partner_id
  left join public.orders o on o.id = t.order_id
  where not coalesce(p_open_only, true) or r.status = 'open'
  order by (r.status <> 'open'), r.created_at
  limit 300;
end;
$$;

create function private.admin_resolve_chat_report(p_report uuid, p_status text, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.chat_reports%rowtype;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_note);
  if p_status not in ('actioned', 'dismissed', 'open') then
    raise exception 'status is actioned, dismissed or open' using errcode = '22023';
  end if;
  select * into r from public.chat_reports where id = p_report for update;
  if r.id is null then
    raise exception 'unknown report' using errcode = 'P0001';
  end if;
  update public.chat_reports set
    status = p_status,
    resolution_note = case when p_status = 'open' then null else left(btrim(p_note), 500) end,
    reviewed_by = case when p_status = 'open' then null else (select auth.uid()) end,
    reviewed_at = case when p_status = 'open' then null else now() end
  where id = p_report;
  perform private.audit('admin_resolve_chat_report', 'chat_reports', p_report::text,
    jsonb_build_object('status', r.status), jsonb_build_object('status', p_status), btrim(p_note));
end;
$$;

-- ---------------------------------------------------------------- discount
create function private.admin_set_discount(p_partner uuid, p_pct integer, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old smallint;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_reason);
  if p_pct is null or p_pct not between 0 and 30 then
    raise exception 'the discount must be 0 to 30 %%' using errcode = '22023';
  end if;
  select app_discount_pct into v_old from public.partners where id = p_partner for update;
  if not found then
    raise exception 'unknown shop' using errcode = 'P0001';
  end if;
  update public.partners set app_discount_pct = p_pct where id = p_partner;
  perform private.audit('admin_set_discount', 'partners', p_partner::text,
    jsonb_build_object('app_discount_pct', v_old), jsonb_build_object('app_discount_pct', p_pct), btrim(p_reason));
end;
$$;

-- ---------------------------------------------------------------- commission
-- p_month: any day in the month (IST). Every live shop is listed, with 0
-- when it has no completed app orders that month.
create function private.admin_commission(p_month date default null)
returns table (partner_id uuid, shop_name text, orders integer, base_paise bigint, commission_paise bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', coalesce(p_month, (now() at time zone 'Asia/Kolkata')::date))::date;
begin
  perform private.require_super_admin();
  return query
  select p.id, p.shop_name, count(c.order_id)::int, coalesce(sum(c.base_paise), 0)::bigint,
         coalesce(sum(c.commission_paise), 0)::bigint
  from public.partners p
  left join public.commission_entries c on c.partner_id = p.id and c.month = v_month
  where p.status = 'live' or c.order_id is not null
  group by p.id, p.shop_name
  order by coalesce(sum(c.commission_paise), 0) desc, p.shop_name;
end;
$$;

create function private.admin_shop_commission(p_partner uuid)
returns table (month date, orders integer, base_paise bigint, commission_paise bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  return query
  select c.month, count(*)::int, sum(c.base_paise)::bigint, sum(c.commission_paise)::bigint
  from public.commission_entries c
  where c.partner_id = p_partner
  group by c.month
  order by c.month desc
  limit 24;
end;
$$;

-- ---------------------------------------------------------------- API wrappers
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname as name,
           pg_get_function_arguments(p.oid) as args, pg_get_function_result(p.oid) as result,
           pg_get_function_identity_arguments(p.oid) as ident
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private'
      and p.proname in ('admin_dashboard', 'admin_orders', 'admin_issues', 'admin_update_issue', 'admin_chat_reports',
                        'admin_resolve_chat_report', 'admin_set_discount', 'admin_commission', 'admin_shop_commission')
  loop
    execute format('revoke execute on function %s from public, anon', f.sig);
    execute format('grant execute on function %s to authenticated', f.sig);
    execute format(
      'create function public.%I(%s) returns %s language sql %s security invoker set search_path = %L begin atomic %s; end',
      f.name, f.args, f.result,
      case when f.result like 'TABLE%' then 'stable' else 'volatile' end,
      '',
      case when f.result like 'TABLE%'
           then format('select * from private.%I(%s)', f.name,
                  (select string_agg(split_part(btrim(a), ' ', 1), ', ')
                   from unnest(string_to_array(f.ident, ',')) a where btrim(a) <> ''))
           else format('select private.%I(%s)', f.name,
                  (select string_agg(split_part(btrim(a), ' ', 1), ', ')
                   from unnest(string_to_array(f.ident, ',')) a where btrim(a) <> ''))
      end);
    execute format('revoke execute on function public.%I(%s) from public, anon', f.name, f.ident);
    execute format('grant execute on function public.%I(%s) to authenticated', f.name, f.ident);
  end loop;
end;
$$;
