-- Saved addresses and pickups can carry the exact spot (user, 2026-12-12):
-- "Use my current location" takes the phone's precise position once; the
-- shop opens it in Google Maps (an external link, no Maps SDK: spec §5 "no
-- Google Maps in v1" still holds inside the app). The spot is personal data
-- like the address: only the customer (saved addresses) and the order's shop
-- (staff with the order) see it, never in notifications or logs, and it is
-- cleared with the pickup address 7 days after the order ends.

alter table public.customer_addresses
  add column lat double precision check (lat between -90 and 90),
  add column lng double precision check (lng between -180 and 180),
  add constraint customer_addresses_spot_check check ((lat is null) = (lng is null));
grant insert (lat, lng), update (lat, lng) on table public.customer_addresses to authenticated;

alter table public.orders
  add column pickup_lat double precision check (pickup_lat between -90 and 90),
  add column pickup_lng double precision check (pickup_lng between -180 and 180),
  add constraint orders_pickup_spot_check check ((pickup_lat is null) = (pickup_lng is null));
comment on column public.orders.pickup_lat is 'PII: the pickup spot. Cleared with pickup_address 7 days after the order ends.';

-- ---------------------------------------------------------------- booking
drop function public.create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean, text);
drop function private.create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean, text);

create function private.create_order_request(
  p_partner uuid, p_items jsonb, p_family_member uuid default null,
  p_mode public.order_mode default 'shop_visit', p_slot_start timestamptz default null,
  p_slot_end timestamptz default null, p_ready_date date default null, p_notes text default null,
  p_express boolean default false, p_pickup_address text default null,
  p_pickup_lat double precision default null, p_pickup_lng double precision default null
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
  if (p_pickup_lat is null) <> (p_pickup_lng is null)
     or p_pickup_lat not between -90 and 90 or p_pickup_lng not between -180 and 180 then
    raise exception 'the pickup spot is not valid' using errcode = 'P0001';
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
                             discount_pct, pickup_fee_paise, pickup_address, express_pct, pickup_lat, pickup_lng)
  values (private.next_order_code(p.city_id), p.city_id, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'),
          p_partner, p_family_member, v_flow, v_category, 'requested', p_mode, p_express, p_slot_start, p_slot_end,
          private.add_open_minutes(p_partner, now(), v_cfg.request_reply_minutes),
          v_ready, case when v_quote_only then null else v_estimate end,
          coalesce(private.commission_rate_on(p_partner, private.today_ist()), 1000), p_notes,
          p.app_discount_pct,
          case when p_mode = 'pickup' then coalesce(p.pickup_fee_paise, 0) else 0 end,
          case when p_mode = 'pickup' then btrim(p_pickup_address) end,
          case when p_express then p.express_surcharge_pct else 0 end,
          case when p_mode = 'pickup' then p_pickup_lat end,
          case when p_mode = 'pickup' then p_pickup_lng end)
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

create function public.create_order_request(
  p_partner uuid, p_items jsonb, p_family_member uuid default null,
  p_mode public.order_mode default 'shop_visit', p_slot_start timestamptz default null,
  p_slot_end timestamptz default null, p_ready_date date default null, p_notes text default null,
  p_express boolean default false, p_pickup_address text default null,
  p_pickup_lat double precision default null, p_pickup_lng double precision default null)
returns uuid language sql security invoker set search_path = ''
begin atomic
  select private.create_order_request(p_partner, p_items, p_family_member, p_mode, p_slot_start, p_slot_end,
                                      p_ready_date, p_notes, p_express, p_pickup_address, p_pickup_lat, p_pickup_lng);
end;

do $$
declare
  f text := 'create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean, text, double precision, double precision)';
begin
  execute format('revoke execute on function private.%s from public, anon', f);
  execute format('grant execute on function private.%s to authenticated', f);
  execute format('revoke execute on function public.%s from public, anon', f);
  execute format('grant execute on function public.%s to authenticated', f);
end $$;

-- ---------------------------------------------------------------- clean-up
create or replace function private.purge_expired_data()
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
  update public.orders set pickup_address = null, pickup_lat = null, pickup_lng = null
  where (pickup_address is not null or pickup_lat is not null)
    and status in ('completed', 'resolved', 'declined', 'expired', 'no_show', 'cancelled_by_customer',
                   'cancelled_by_partner')
    and coalesce(completed_at, cancelled_at, updated_at) < now() - interval '7 days';
  get diagnostics n_addresses = row_count;
  return jsonb_build_object('chat_messages_deleted', n_messages, 'pickup_addresses_cleared', n_addresses);
end;
$$;
