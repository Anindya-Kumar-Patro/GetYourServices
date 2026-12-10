-- Section 5 step 1a: app-booking discount, pickup on the order, the bill
-- ("What to pay") and the commission record.
-- Rules (user, 2026-12-09; docs/sections/SECTION_5.md):
--   - Each shop picks its app-booking discount, 0-30 %. The owner sets it
--     (money setting: view_money). Each order freezes the rate it was booked at.
--   - Prices already include GST: the bill is items - discount + pickup fee.
--     The discount applies to the items only, never to the pickup fee.
--   - Pickup: the shop's fee (0 = free) is frozen on the order; the customer
--     gives the address and the time.
--   - Customers pay the shop directly (cash / UPI). The customer of an order
--     sees the shop's UPI ID once the shop has the items.
--   - Commission is recorded when an app order completes, on the items after
--     the discount (not the pickup fee). Statements come in a later section.

-- ---------------------------------------------------------------- shop discount
alter table public.partners
  add column app_discount_pct smallint not null default 0 check (app_discount_pct between 0 and 30);
comment on column public.partners.app_discount_pct is
  'Discount for orders booked in the app, 0-30 %. Owner sets it with set_app_discount(); orders freeze it.';

create function private.set_app_discount(p_partner uuid, p_pct integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_perm(p_partner, 'view_money');
  if p_pct is null or p_pct not between 0 and 30 then
    raise exception 'the discount must be 0 to 30 %%' using errcode = 'P0001';
  end if;
  update public.partners set app_discount_pct = p_pct where id = p_partner;
end;
$$;

-- ---------------------------------------------------------------- order columns
alter table public.orders
  add column discount_pct smallint not null default 0 check (discount_pct between 0 and 30),
  add column pickup_fee_paise bigint not null default 0 check (pickup_fee_paise >= 0),
  add column pickup_address text check (length(btrim(pickup_address)) between 5 and 300);
comment on column public.orders.discount_pct is 'The shop''s app-booking discount when the order was made (frozen).';
comment on column public.orders.pickup_fee_paise is 'Pickup fee when the order was made (frozen; 0 = free or not a pickup).';
comment on column public.orders.pickup_address is
  'PII: where to pick up. Shop staff see it; cleared 7 days after the order ends. Never in logs or notifications.';

-- ---------------------------------------------------------------- the bill
-- items = the final amount once the shop has counted / weighed, else the
-- estimate. Null items (quote not yet given) -> null totals.
create function private.bill_of(o public.orders)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'basis', case when o.amount_final_paise is not null then 'final'
                  when o.amount_estimated_paise is not null then 'estimate' end,
    'items_paise', b.items,
    'discount_pct', o.discount_pct,
    'discount_paise', b.discount,
    'pickup_fee_paise', o.pickup_fee_paise,
    'total_paise', b.items - b.discount + o.pickup_fee_paise)
  from (select coalesce(o.amount_final_paise, o.amount_estimated_paise) as items,
               round(coalesce(o.amount_final_paise, o.amount_estimated_paise) * o.discount_pct / 100.0)::bigint as discount) b;
$$;

-- "What to pay": the same bill for the customer and the shop, with the lines,
-- what was paid, and the shop's UPI ID for the customer once the shop has
-- the items (until it is delivered).
create function private.get_order_bill(p_order uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_upi text;
  v_shop text;
begin
  select * into o from public.orders where id = p_order;
  if o.id is null or not private.can_see_order(p_order) then
    raise exception 'unknown order' using errcode = 'P0001';
  end if;
  select p.shop_name, pp.upi_id into v_shop, v_upi
  from public.partners p left join public.partner_private pp on pp.partner_id = p.id
  where p.id = o.partner_id;
  return private.bill_of(o) || jsonb_build_object(
    'order_code', o.code,
    'status', o.status,
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object('label', i.label, 'pricing_mode', i.pricing_mode, 'qty', i.qty,
                                          'weight_g', i.weight_g, 'unit_price_paise', i.unit_price_paise)
                       order by i.label, i.id)
      from public.order_items i where i.order_id = o.id), '[]'),
    'amount_paid_paise', o.amount_paid_paise,
    'payment_mode', o.payment_mode,
    'paid_at', o.paid_at,
    'payee_name', v_shop,
    'upi_id', case when o.status in ('received', 'in_progress', 'ready', 'delivered')
                    and (o.customer_id = (select auth.uid()) or private.has_shop_permission(o.partner_id, 'view_orders'))
                   then v_upi end);
end;
$$;

-- ---------------------------------------------------------------- booking
-- Replaces Section 2's version: adds the pickup address, freezes the
-- discount and the pickup fee, and asks for a time for pickups.
drop function public.create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean);
drop function private.create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean);

create function private.create_order_request(
  p_partner uuid, p_items jsonb, p_family_member uuid default null,
  p_mode public.order_mode default 'shop_visit', p_slot_start timestamptz default null,
  p_slot_end timestamptz default null, p_ready_date date default null, p_notes text default null,
  p_express boolean default false, p_pickup_address text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  p public.partners%rowtype;
  v_name text;
  v_flow public.flow_type;
  v_category smallint;
  v_from date := coalesce((p_slot_start at time zone 'Asia/Kolkata')::date, private.today_ist());
  v_earliest date;
  v_ready date;
  v_estimate bigint := 0;
  v_quote_only boolean := false;
  v_id uuid;
  it jsonb;
  s public.services%rowtype;
  v_qty numeric;
  v_line bigint;
  v_cfg public.app_config%rowtype;
begin
  select display_name into v_name from public.profiles where id = v_user and phone is not null;
  if not found then
    raise exception 'verify your mobile number first' using errcode = 'P0001';
  end if;
  select * into p from public.partners where id = p_partner and status = 'live' for update;
  if p.id is null then
    raise exception 'this shop is not available' using errcode = 'P0001';
  end if;
  if not p.accepting_requests then
    raise exception 'this shop is not taking requests right now' using errcode = 'P0001';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 20 then
    raise exception 'add between 1 and 20 items' using errcode = 'P0001';
  end if;
  if p_family_member is not null and not exists (
      select 1 from public.family_members where id = p_family_member and customer_id = v_user) then
    raise exception 'unknown family member' using errcode = 'P0001';
  end if;
  if p_mode = 'home_visit' and not p.home_measurement_enabled then
    raise exception 'this shop does not do home visits' using errcode = 'P0001';
  end if;
  if p_mode = 'pickup' and not p.pickup_enabled then
    raise exception 'this shop does not pick up' using errcode = 'P0001';
  end if;
  if p_mode = 'pickup' and coalesce(length(btrim(p_pickup_address)), 0) not between 5 and 300 then
    raise exception 'enter the pickup address' using errcode = 'P0001';
  end if;
  if p_mode = 'pickup' and p_slot_start is null then
    raise exception 'choose a pickup time' using errcode = 'P0001';
  end if;
  if p_express and not p.express_enabled then
    raise exception 'this shop does not offer express' using errcode = 'P0001';
  end if;
  if p_slot_start is not null and p_slot_start < now() - interval '5 minutes' then
    raise exception 'the visit time has passed' using errcode = 'P0001';
  end if;

  -- validate items, work out flow, category, estimate, earliest date
  for it in select * from jsonb_array_elements(p_items) loop
    select * into s from public.services where id = (it ->> 'service_id')::uuid and partner_id = p_partner and active;
    if s.id is null then
      raise exception 'a service is not available' using errcode = 'P0001';
    end if;
    if v_flow is null then
      v_flow := s.flow_type; v_category := s.category_id;
    elsif v_flow <> s.flow_type or v_category <> s.category_id then
      raise exception 'one request is for one kind of service' using errcode = 'P0001';
    end if;
    if p_express and not s.express_allowed then
      raise exception 'express is not available for every item' using errcode = 'P0001';
    end if;
    if (it ? 'measurement_set_id') and not exists (
        select 1 from public.measurement_sets ms join public.family_members fm on fm.id = ms.family_member_id
        where ms.id = (it ->> 'measurement_set_id')::uuid and fm.customer_id = v_user) then
      raise exception 'unknown measurements' using errcode = 'P0001';
    end if;
    v_qty := coalesce((it ->> 'qty')::numeric, 1);
    if v_qty <= 0 or v_qty > 100 then
      raise exception 'quantity must be between 1 and 100' using errcode = 'P0001';
    end if;
    v_line := case s.pricing_mode
      when 'quote_only' then null
      when 'per_kg' then (s.price_paise * coalesce((it ->> 'weight_g')::numeric, 1000) / 1000)::bigint
      else (s.price_paise * v_qty)::bigint end;
    if v_line is null then v_quote_only := true; else v_estimate := v_estimate + v_line; end if;
    v_ready := private.earliest_ready_date(s.id, v_from, v_qty);
    if v_ready is null then
      raise exception 'this shop is fully booked for the next 6 months' using errcode = 'P0001';
    end if;
    v_earliest := greatest(v_earliest, v_ready);
  end loop;

  if p_ready_date is null then
    v_ready := v_earliest;
  elsif p_ready_date >= v_earliest or p_express then
    if p_ready_date < private.today_ist() then
      raise exception 'the ready date has passed' using errcode = 'P0001';
    end if;
    v_ready := p_ready_date;
  else
    raise exception 'the earliest ready date is %', v_earliest using errcode = 'P0001';
  end if;

  select * into v_cfg from public.app_config where id = 1;
  insert into public.orders (code, city_id, customer_id, customer_name, partner_id, family_member_id, flow_type,
                             category_id, status, mode, express, slot_start, slot_end, respond_by,
                             promised_ready_date, amount_estimated_paise, commission_rate_bps, notes,
                             discount_pct, pickup_fee_paise, pickup_address)
  values (private.next_order_code(p.city_id), p.city_id, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'),
          p_partner, p_family_member, v_flow, v_category, 'requested', p_mode, p_express, p_slot_start, p_slot_end,
          private.add_open_minutes(p_partner, now(), v_cfg.request_reply_minutes),
          v_ready, case when v_quote_only then null else v_estimate end,
          coalesce(private.commission_rate_on(p_partner, private.today_ist()), 1000), p_notes,
          p.app_discount_pct,
          case when p_mode = 'pickup' then coalesce(p.pickup_fee_paise, 0) else 0 end,
          case when p_mode = 'pickup' then btrim(p_pickup_address) end)
  returning id into v_id;

  insert into public.order_items (order_id, service_id, service_version, garment_type_id, label, pricing_mode, qty,
                                  weight_g, unit_price_paise, measurement_set_id, notes)
  select v_id, s2.id, s2.version, s2.garment_type_id,
         coalesce(s2.custom_name, g.name ->> 'en'), s2.pricing_mode, coalesce((i ->> 'qty')::numeric, 1),
         (i ->> 'weight_g')::integer, s2.price_paise, (i ->> 'measurement_set_id')::uuid, i ->> 'notes'
  from jsonb_array_elements(p_items) i
  join public.services s2 on s2.id = (i ->> 'service_id')::uuid
  left join public.garment_types g on g.id = s2.garment_type_id;

  insert into public.order_events (order_id, kind, to_status, actor_id, actor_role)
  values (v_id, 'created', 'requested', v_user, 'customer');
  return v_id;
end;
$$;

-- ---------------------------------------------------------------- commission
create table public.commission_entries (
  order_id uuid primary key references public.orders (id) on delete cascade,
  partner_id uuid not null references public.partners (id),
  month date not null check (extract(day from month) = 1),   -- IST month of completion
  base_paise bigint not null check (base_paise >= 0),         -- items after the app discount
  rate_bps integer not null check (rate_bps between 0 and 10000),
  commission_paise bigint not null check (commission_paise >= 0),
  created_at timestamptz not null default now()
);
comment on table public.commission_entries is
  'One row per completed app order: what Dwaartak earns. Written only by the completion trigger. Monthly statements read it.';
create index commission_entries_partner_month_idx on public.commission_entries (partner_id, month);

create function private.accrue_commission()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_bill jsonb;
  v_base bigint;
begin
  if new.status = 'completed' and old.status is distinct from 'completed' and new.source = 'app' then
    v_bill := private.bill_of(new);
    v_base := greatest(coalesce((v_bill ->> 'items_paise')::bigint - (v_bill ->> 'discount_paise')::bigint,
                                new.amount_paid_paise - new.pickup_fee_paise, 0), 0);
    insert into public.commission_entries (order_id, partner_id, month, base_paise, rate_bps, commission_paise)
    values (new.id, new.partner_id,
            date_trunc('month', coalesce(new.completed_at, now()) at time zone 'Asia/Kolkata')::date,
            v_base, new.commission_rate_bps, round(v_base * new.commission_rate_bps / 10000.0)::bigint)
    on conflict (order_id) do nothing;
  end if;
  return null;
end;
$$;
create trigger orders_accrue_commission after update of status on public.orders
for each row when (new.status = 'completed') execute function private.accrue_commission();

alter table public.commission_entries enable row level security;
create policy "Owner and admins read commission" on public.commission_entries for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_money')) or (select private.is_admin()));
revoke all on table public.commission_entries from anon, authenticated;
grant select on table public.commission_entries to authenticated;

-- ---------------------------------------------------------------- grants + wrappers
revoke execute on function private.bill_of(public.orders), private.accrue_commission() from public, anon, authenticated;

create function public.set_app_discount(p_partner uuid, p_pct integer)
returns void language sql security invoker set search_path = ''
begin atomic select private.set_app_discount(p_partner, p_pct); end;

create function public.get_order_bill(p_order uuid)
returns jsonb language sql stable security invoker set search_path = ''
begin atomic select private.get_order_bill(p_order); end;

create function public.create_order_request(
  p_partner uuid, p_items jsonb, p_family_member uuid default null,
  p_mode public.order_mode default 'shop_visit', p_slot_start timestamptz default null,
  p_slot_end timestamptz default null, p_ready_date date default null, p_notes text default null,
  p_express boolean default false, p_pickup_address text default null)
returns uuid language sql security invoker set search_path = ''
begin atomic
  select private.create_order_request(p_partner, p_items, p_family_member, p_mode, p_slot_start, p_slot_end,
                                      p_ready_date, p_notes, p_express, p_pickup_address);
end;

do $$
declare
  f text;
  impl text[] := array[
    'set_app_discount(uuid, integer)', 'get_order_bill(uuid)',
    'create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean, text)'];
begin
  foreach f in array impl loop
    execute format('revoke execute on function private.%s from public, anon', f);
    execute format('grant execute on function private.%s to authenticated', f);
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end;
$$;
