-- Shops pay a flat ₹99 a month instead of a commission (user decision
-- 2026-12-23, agreed with sales):
--   * the fee starts the month after the shop first goes live (the go-live
--     month is free);
--   * the shop pays Dwaartak by UPI; an admin marks each month paid (or
--     waived), with a reason, audited; nothing happens automatically when a
--     month is unpaid;
--   * no commission on orders any more. Old commission rows stay as history;
--     the admin commission functions go.
--
-- shop_fees            one row per shop per month once paid or waived
--                      (no row = due).
-- my_shop_fees()       the owner's months: due / paid / waived.
-- admin_fees()         every billable shop for one month.
-- admin_set_fee()      mark a month paid / waived / due again.
-- my_agreement(),
-- accept_agreement()   the agreement is now versioned by its terms
--                      (v1-fee99), not by a commission rate.
-- app_config.fee_upi_id / fee_payee_name: where shops pay (public, like any
--                      shop's UPI ID); set by an admin.

-- ---------------------------------------------------------------- terms
create function private.monthly_fee_paise()
returns integer language sql immutable set search_path = '' as $$ select 9900 $$;

create function private.agreement_version()
returns text language sql immutable set search_path = '' as $$ select 'v1-fee99'::text $$;

revoke execute on function private.monthly_fee_paise(), private.agreement_version() from public, anon;
grant execute on function private.monthly_fee_paise(), private.agreement_version() to authenticated;

alter table public.app_config
  add column fee_upi_id text check (fee_upi_id ~ '^[A-Za-z0-9._-]{2,255}@[A-Za-z][A-Za-z0-9.-]{1,63}$'),
  add column fee_payee_name text not null default 'Dwaartak' check (length(fee_payee_name) between 1 and 60);

-- ---------------------------------------------------------------- no commission
-- New orders freeze a 0 % rate, and completion no longer records commission.
create or replace function private.commission_rate_on(p_partner uuid, p_day date)
returns integer language sql stable security definer set search_path = '' as $$ select 0 $$;
revoke execute on function private.commission_rate_on(uuid, date) from public, anon, authenticated;

drop trigger orders_accrue_commission on public.orders;
drop function private.accrue_commission();

drop function public.admin_commission(date);
drop function private.admin_commission(date);
drop function public.admin_shop_commission(uuid);
drop function private.admin_shop_commission(uuid);
drop function public.admin_set_commission(uuid, integer, date, text, bigint, bigint);
drop function private.admin_set_commission(uuid, integer, date, text, bigint, bigint);

-- ---------------------------------------------------------------- agreement
alter table public.partner_agreements add column fee_paise integer check (fee_paise >= 0);

create or replace function private.accept_agreement(p_partner uuid, p_version text, p_device_info jsonb default '{}')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_headers jsonb := coalesce(nullif(current_setting('request.headers', true), '')::jsonb, '{}');
  v_ip text := btrim(split_part(coalesce(v_headers ->> 'x-forwarded-for', v_headers ->> 'x-real-ip', ''), ',', 1));
  v_info jsonb;
begin
  perform private.require_perm(p_partner, 'view_money');
  -- Only the current terms can be accepted (an old app can't accept old text).
  if p_version is distinct from private.agreement_version() then
    raise exception 'update the app to accept the current agreement' using errcode = 'P0001';
  end if;
  select coalesce(jsonb_object_agg(key, left(value #>> '{}', 60)), '{}')
  into v_info
  from jsonb_each(case when jsonb_typeof(p_device_info) = 'object' then p_device_info else '{}' end)
  where key in ('platform', 'app', 'app_version', 'language', 'os', 'web')
    and jsonb_typeof(value) in ('string', 'number', 'boolean');
  if v_ip <> '' then
    v_info := v_info || jsonb_build_object('ip', left(v_ip, 45));
  end if;
  insert into public.partner_agreements (partner_id, version, rate_bps, fee_paise, accepted_by, device_info)
  values (p_partner, p_version, 0, private.monthly_fee_paise(), v_user, v_info);
end;
$$;

-- Needed when never accepted, or the last acceptance was of other terms.
create or replace function private.agreement_needed(p_partner uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_last text;
begin
  perform private.require_perm(p_partner, 'view_money');
  select version into v_last from public.partner_agreements
  where partner_id = p_partner order by accepted_at desc, id desc limit 1;
  return v_last is distinct from private.agreement_version();
end;
$$;

drop function public.my_agreement(uuid);
drop function private.my_agreement(uuid);

create function private.my_agreement(p_partner uuid)
returns table (version text, fee_paise integer, needed boolean, accepted_version text, accepted_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_perm(p_partner, 'view_money');
  return query
    select private.agreement_version(), private.monthly_fee_paise(),
           a.version is distinct from private.agreement_version(),
           a.version, a.accepted_at
    from (select 1) one
    left join lateral (
      select pa.version, pa.accepted_at from public.partner_agreements pa
      where pa.partner_id = p_partner order by pa.accepted_at desc, pa.id desc limit 1
    ) a on true;
end;
$$;

-- ---------------------------------------------------------------- fees
create table public.shop_fees (
  partner_id uuid not null references public.partners (id) on delete cascade,
  month date not null check (month = date_trunc('month', month)::date),
  status text not null check (status in ('paid', 'waived')),
  amount_paise integer not null check (amount_paise >= 0),
  method text check (method in ('upi', 'cash', 'other')),
  note text check (length(note) <= 300),
  recorded_by uuid references auth.users (id) on delete set null,
  recorded_at timestamptz not null default now(),
  primary key (partner_id, month)
);
comment on table public.shop_fees is
  'Monthly fee months an admin marked paid or waived. No row for a billable month = due.';
create index shop_fees_month_idx on public.shop_fees (month);
create index shop_fees_recorded_by_idx on public.shop_fees (recorded_by);

alter table public.shop_fees enable row level security;
create policy "Owner and admins read fees" on public.shop_fees for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_money')) or (select private.is_admin()));
revoke all on table public.shop_fees from anon, authenticated;
grant select on table public.shop_fees to authenticated;

-- First billable month: the month after the shop first went live (IST).
-- Null when it never went live. Closed shops stop being billed.
create function private.fee_first_month(p_partner uuid)
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select (date_trunc('month', p.verified_at at time zone 'Asia/Kolkata') + interval '1 month')::date
  from public.partners p
  where p.id = p_partner and p.verified_at is not null and p.status <> 'closed';
$$;
revoke execute on function private.fee_first_month(uuid) from public, anon, authenticated;

-- The owner's billable months, newest first (up to 24).
create function private.my_shop_fees(p_partner uuid)
returns table (month date, amount_paise integer, status text, method text, recorded_at timestamptz,
               upi_id text, payee_name text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_first date;
  v_now date := date_trunc('month', private.today_ist())::date;
begin
  perform private.require_perm(p_partner, 'view_money');
  v_first := private.fee_first_month(p_partner);
  if v_first is null or v_first > v_now then
    return;
  end if;
  return query
    select m::date, coalesce(f.amount_paise, private.monthly_fee_paise()),
           coalesce(f.status, 'due'), f.method, f.recorded_at, c.fee_upi_id, c.fee_payee_name
    from generate_series(greatest(v_first, (v_now - interval '23 months')::date), v_now, interval '1 month') m
    left join public.shop_fees f on f.partner_id = p_partner and f.month = m::date
    cross join (select fee_upi_id, fee_payee_name from public.app_config where id = 1) c
    order by m desc;
end;
$$;

-- Every shop billable in the month of p_month (IST), unpaid first.
create function private.admin_fees(p_month date default null)
returns table (partner_id uuid, shop_name text, shop_code text, status text, amount_paise integer,
               method text, note text, recorded_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', coalesce(p_month, private.today_ist()))::date;
begin
  perform private.require_super_admin();
  return query
    select p.id, p.shop_name, p.shop_code, coalesce(f.status, 'due'),
           coalesce(f.amount_paise, private.monthly_fee_paise()), f.method, f.note, f.recorded_at
    from public.partners p
    left join public.shop_fees f on f.partner_id = p.id and f.month = v_month
    where private.fee_first_month(p.id) <= v_month
    order by (f.status is null) desc, p.shop_name;
end;
$$;

-- p_status: 'paid' (p_method required), 'waived', or 'due' (undo).
create function private.admin_set_fee(p_partner uuid, p_month date, p_status text, p_method text, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', p_month)::date;
  v_old public.shop_fees;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_reason);
  if p_status not in ('paid', 'waived', 'due') then
    raise exception 'status must be paid, waived or due' using errcode = '22023';
  end if;
  if p_status = 'paid' and coalesce(p_method, '') not in ('upi', 'cash', 'other') then
    raise exception 'say how it was paid' using errcode = '22023';
  end if;
  if private.fee_first_month(p_partner) is null or v_month < private.fee_first_month(p_partner)
     or v_month > date_trunc('month', private.today_ist())::date then
    raise exception 'that month is not billable for this shop' using errcode = 'P0001';
  end if;
  select * into v_old from public.shop_fees where partner_id = p_partner and month = v_month for update;
  if p_status = 'due' then
    delete from public.shop_fees where partner_id = p_partner and month = v_month;
  else
    insert into public.shop_fees (partner_id, month, status, amount_paise, method, note, recorded_by)
    values (p_partner, v_month, p_status, private.monthly_fee_paise(),
            case when p_status = 'paid' then p_method end, btrim(p_reason), (select auth.uid()))
    on conflict (partner_id, month) do update
      set status = excluded.status, method = excluded.method, note = excluded.note,
          recorded_by = excluded.recorded_by, recorded_at = now();
  end if;
  perform private.audit('admin_set_fee', 'shop_fees', p_partner::text || ':' || v_month::text,
    case when v_old.partner_id is null then jsonb_build_object('status', 'due')
         else jsonb_build_object('status', v_old.status, 'method', v_old.method) end,
    jsonb_build_object('status', p_status, 'method', case when p_status = 'paid' then p_method end),
    btrim(p_reason));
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
    where n.nspname = 'private' and p.proname in ('my_agreement', 'my_shop_fees', 'admin_fees', 'admin_set_fee')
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
