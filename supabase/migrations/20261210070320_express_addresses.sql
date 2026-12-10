-- Section 5 step 2, after review (user, 2026-12-10):
-- 1. Express on the bill only when the customer chooses it. The order
--    freezes the shop's express surcharge (0 when not express). The bill:
--      items + express (items x surcharge %) - app discount + pickup fee.
--    The app discount applies to the work (items + express), never to the
--    pickup fee. Commission is on the work after the discount.
--    Pickup (collect and bring back) is charged only when chosen (step 1).
-- 2. Saved addresses: customers keep up to 10 named places (Home, Office,
--    or their own name) and add, rename, edit and delete them. Only the
--    customer reads them; a booking copies the text onto the order.

-- ---------------------------------------------------------------- express
alter table public.orders
  add column express_pct smallint not null default 0 check (express_pct between 0 and 200);
comment on column public.orders.express_pct is
  'Express surcharge % when the customer chose express (frozen; 0 = not express).';

create or replace function private.bill_of(o public.orders)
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
    'express_pct', o.express_pct,
    'express_paise', b.express,
    'discount_pct', o.discount_pct,
    'discount_paise', b.discount,
    'pickup_fee_paise', o.pickup_fee_paise,
    'total_paise', b.items + b.express - b.discount + o.pickup_fee_paise)
  from (select x.items, x.express, round((x.items + x.express) * o.discount_pct / 100.0)::bigint as discount
        from (select coalesce(o.amount_final_paise, o.amount_estimated_paise) as items,
                     round(coalesce(o.amount_final_paise, o.amount_estimated_paise) * o.express_pct / 100.0)::bigint
                       as express) x) b;
$$;

-- Commission base: the work after the discount = total - pickup fee.
create or replace function private.accrue_commission()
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
    v_base := greatest(coalesce((v_bill ->> 'total_paise')::bigint - new.pickup_fee_paise,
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

-- Booking freezes the surcharge when express is chosen.
create or replace function private.create_order_request(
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
                             discount_pct, pickup_fee_paise, pickup_address, express_pct)
  values (private.next_order_code(p.city_id), p.city_id, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'),
          p_partner, p_family_member, v_flow, v_category, 'requested', p_mode, p_express, p_slot_start, p_slot_end,
          private.add_open_minutes(p_partner, now(), v_cfg.request_reply_minutes),
          v_ready, case when v_quote_only then null else v_estimate end,
          coalesce(private.commission_rate_on(p_partner, private.today_ist()), 1000), p_notes,
          p.app_discount_pct,
          case when p_mode = 'pickup' then coalesce(p.pickup_fee_paise, 0) else 0 end,
          case when p_mode = 'pickup' then btrim(p_pickup_address) end,
          case when p_express then p.express_surcharge_pct else 0 end)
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

-- ---------------------------------------------------------------- saved addresses
create type public.address_kind as enum ('home', 'office', 'other');

create table public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind public.address_kind not null default 'other',
  name text check (length(btrim(name)) between 1 and 30),       -- the customer's own name ("Mum's place")
  address text not null check (length(btrim(address)) between 5 and 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.customer_addresses is
  'PII: a customer''s saved places for pickup. Only the customer reads them. Never in logs or notifications.';
create index customer_addresses_customer_idx on public.customer_addresses (customer_id, created_at);

create function private.check_address_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.updated_at := now();
  if tg_op = 'INSERT' then
    perform pg_advisory_xact_lock(hashtextextended(new.customer_id::text, 7));
    if (select count(*) from public.customer_addresses where customer_id = new.customer_id) >= 10 then
      raise exception 'you can save up to 10 addresses' using errcode = 'P0001';
    end if;
  end if;
  return new;
end;
$$;
create trigger customer_addresses_limit before insert or update on public.customer_addresses
for each row execute function private.check_address_limit();

alter table public.customer_addresses enable row level security;
create policy "Customers read their addresses" on public.customer_addresses for select to authenticated
  using ((select auth.uid()) = customer_id);
create policy "Customers add their addresses" on public.customer_addresses for insert to authenticated
  with check ((select auth.uid()) = customer_id);
create policy "Customers change their addresses" on public.customer_addresses for update to authenticated
  using ((select auth.uid()) = customer_id) with check ((select auth.uid()) = customer_id);
create policy "Customers delete their addresses" on public.customer_addresses for delete to authenticated
  using ((select auth.uid()) = customer_id);
revoke all on table public.customer_addresses from anon, authenticated;
grant select, delete on table public.customer_addresses to authenticated;
grant insert (kind, name, address), update (kind, name, address) on table public.customer_addresses to authenticated;
revoke execute on function private.check_address_limit() from public, anon, authenticated;
