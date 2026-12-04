-- Orders (Section 2, step 6).
--   orders, order_items, quotes, order_events (append-only history),
--   order_media; order codes CITY-YYMM-NNNN; opening-hours clock; earliest
--   ready date from capacity; the transition rules table; RPCs for every
--   change. Apps have SELECT only on these tables: every write is an RPC, so
--   status can never be set directly.
-- Rules: docs/SPEC.md §10-11, docs/DECISIONS.md (timers, capacity, holds).

create type public.order_status as enum (
  -- Flow A (custom order)
  'requested', 'accepted', 'declined', 'expired', 'quoted', 'change_requested', 'confirmed',
  'quote_declined', 'quote_expired', 'measuring', 'in_progress', 'trial_ready',
  'alteration_after_trial', 'ready', 'delivered', 'completed', 'disputed', 'resolved',
  -- Flow B (quick job) adds
  'received', 'no_show',
  -- Flow C (catalogue)
  'hold_requested', 'hold_declined', 'awaiting_token', 'reserved', 'collected', 'handed_off',
  'reservation_expired',
  -- any flow
  'cancelled_by_customer', 'cancelled_by_partner'
);
create type public.order_mode as enum ('shop_visit', 'home_visit', 'pickup', 'dropoff');
create type public.order_source as enum ('app', 'walk_in');
create type public.quote_status as enum ('sent', 'accepted', 'change_requested', 'declined', 'expired', 'superseded');
create type public.media_stage as enum ('reference', 'received', 'in_progress', 'ready', 'damage', 'delivery');

-- ---------------------------------------------------------------- tables
create table public.orders (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z]{3}-[0-9]{4}-[0-9]{4,}$'),
  city_id smallint not null references public.cities (id),
  customer_id uuid references auth.users (id) on delete set null,   -- null for walk-in orders
  customer_name text not null check (length(btrim(customer_name)) between 1 and 80),  -- snapshot for the shop
  partner_id uuid not null references public.partners (id),
  family_member_id uuid references public.family_members (id) on delete set null,
  flow_type public.flow_type not null,
  category_id smallint not null references public.service_categories (id),
  status public.order_status not null,
  mode public.order_mode not null default 'shop_visit',
  source public.order_source not null default 'app',
  express boolean not null default false,
  slot_start timestamptz,
  slot_end timestamptz,
  respond_by timestamptz,                -- shop must answer by (opening-hours clock)
  hold_expires_at timestamptz,           -- catalogue: token deadline, then end of slot
  promised_ready_date date,
  revised_ready_date date,
  revision_count smallint not null default 0,
  accepted_quote_id uuid,
  amount_estimated_paise bigint check (amount_estimated_paise >= 0),
  amount_final_paise bigint check (amount_final_paise >= 0),
  final_approval_requested_at timestamptz,
  final_approved_at timestamptz,
  amount_paid_paise bigint check (amount_paid_paise >= 0),
  payment_mode text check (payment_mode in ('cash', 'upi', 'other')),
  paid_at timestamptz,
  token_paise bigint check (token_paise > 0),
  token_received_at timestamptz,
  commission_rate_bps integer not null,  -- frozen when the order is made
  assigned_member_id uuid references public.partner_members (id) on delete set null,
  parent_order_id uuid references public.orders (id) on delete set null,
  notes text check (length(notes) <= 1000),
  status_note text,                      -- reason for decline / cancel / no-show
  delivered_at timestamptz,
  completed_at timestamptz,
  cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (slot_end is null or slot_end > slot_start)
);
create index orders_customer_idx on public.orders (customer_id, created_at desc);
create index orders_partner_status_idx on public.orders (partner_id, status);
create index orders_partner_created_idx on public.orders (partner_id, created_at desc);
create index orders_status_respond_idx on public.orders (status, respond_by) where respond_by is not null;
create index orders_status_hold_idx on public.orders (status, hold_expires_at) where hold_expires_at is not null;
create index orders_city_idx on public.orders (city_id);
create index orders_category_idx on public.orders (category_id);
create index orders_family_member_idx on public.orders (family_member_id);
create index orders_assigned_idx on public.orders (assigned_member_id);
create index orders_parent_idx on public.orders (parent_order_id);
create trigger orders_touch before update on public.orders
for each row execute function private.touch_updated_at();

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  service_id uuid references public.services (id),
  service_version integer,
  catalogue_item_id uuid references public.catalogue_items (id),
  garment_type_id smallint references public.garment_types (id),
  label text not null,                    -- what the line says, frozen
  pricing_mode public.pricing_mode,
  qty numeric(10, 2) not null default 1 check (qty > 0),
  weight_g integer check (weight_g > 0),
  unit_price_paise bigint check (unit_price_paise >= 0),
  measurement_set_id uuid references public.measurement_sets (id) on delete set null,
  notes text check (length(notes) <= 500),
  tag_no text check (length(tag_no) <= 20),
  check ((service_id is null) <> (catalogue_item_id is null))
);
create index order_items_order_idx on public.order_items (order_id);
create index order_items_service_idx on public.order_items (service_id);
create index order_items_catalogue_idx on public.order_items (catalogue_item_id);
create index order_items_garment_idx on public.order_items (garment_type_id);
create index order_items_measurement_idx on public.order_items (measurement_set_id);

create table public.quotes (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  version integer not null,
  line_items jsonb not null check (jsonb_typeof(line_items) = 'array' and jsonb_array_length(line_items) between 1 and 30),
  total_paise bigint not null check (total_paise >= 0),
  advance_paise bigint not null default 0 check (advance_paise >= 0),
  ready_date date not null,
  valid_until timestamptz not null,
  status public.quote_status not null default 'sent',
  note text check (length(note) <= 500),
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  unique (order_id, version),
  check (advance_paise <= total_paise)
);
create index quotes_created_by_idx on public.quotes (created_by);
create index quotes_status_valid_idx on public.quotes (status, valid_until) where status = 'sent';
alter table public.orders add constraint orders_accepted_quote_fk
  foreign key (accepted_quote_id) references public.quotes (id) on delete set null;
create index orders_accepted_quote_idx on public.orders (accepted_quote_id);

create table public.order_events (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders (id) on delete cascade,
  kind text not null check (kind in ('created', 'status', 'quote', 'date_revised', 'amount', 'token', 'revert')),
  from_status public.order_status,
  to_status public.order_status,
  actor_id uuid references auth.users (id) on delete set null,
  actor_role text not null check (actor_role in ('customer', 'shop', 'system', 'admin')),
  employee_code text,
  note text check (length(note) <= 500),
  created_at timestamptz not null default now()
);
create index order_events_order_idx on public.order_events (order_id, id);
create index order_events_actor_idx on public.order_events (actor_id);

create table public.order_media (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  stage public.media_stage not null,
  storage_path text not null,
  uploaded_by uuid default auth.uid() references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  check (storage_path ~ ('^' || order_id::text || '/'))
);
create index order_media_order_idx on public.order_media (order_id);
create index order_media_uploaded_by_idx on public.order_media (uploaded_by);

-- Per city, per month counter for human-readable codes.
create table private.order_code_counters (
  city_id smallint not null,
  yymm text not null,
  last_no integer not null,
  primary key (city_id, yymm)
);

-- ---------------------------------------------------------------- time
create function private.today_ist()
returns date
language sql
stable
security invoker
set search_path = ''
as $$
  select (now() at time zone 'Asia/Kolkata')::date;
$$;

-- Open for business that day: not a holiday, and has hours that weekday
-- (a shop with no hours at all yet counts every non-holiday as open).
create function private.is_open_day(p_partner uuid, p_day date)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (select 1 from public.partner_holidays h
                     where h.partner_id = p_partner and p_day between h.from_date and h.to_date)
     and (exists (select 1 from public.partner_hours ph
                  where ph.partner_id = p_partner and ph.weekday = extract(isodow from p_day))
          or not exists (select 1 from public.partner_hours ph where ph.partner_id = p_partner));
$$;

-- Adds minutes of the shop's opening time. A request at 21:00 to a shop
-- that opens at 10:00 with a 60-minute clock is due at 11:00 next open day.
create function private.add_open_minutes(p_partner uuid, p_from timestamptz, p_minutes integer)
returns timestamptz
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  tz constant text := 'Asia/Kolkata';
  cursor_ts timestamp := p_from at time zone tz;
  d date := (p_from at time zone tz)::date;
  remaining numeric := p_minutes;
  iv record;
  seg_start timestamp;
  seg_end timestamp;
  seg_minutes numeric;
begin
  if not exists (select 1 from public.partner_hours where partner_id = p_partner) then
    return p_from + make_interval(mins => p_minutes);
  end if;
  for i in 0..60 loop
    if not exists (select 1 from public.partner_holidays h
                   where h.partner_id = p_partner and d between h.from_date and h.to_date) then
      for iv in select opens, closes from public.partner_hours
                where partner_id = p_partner and weekday = extract(isodow from d) order by opens loop
        seg_start := greatest(d + iv.opens, cursor_ts);
        seg_end := d + iv.closes;
        if seg_end > seg_start then
          seg_minutes := extract(epoch from seg_end - seg_start) / 60;
          if remaining <= seg_minutes then
            return (seg_start + make_interval(secs => (remaining * 60)::double precision)) at time zone tz;
          end if;
          remaining := remaining - seg_minutes;
        end if;
      end loop;
    end if;
    d := d + 1;
  end loop;
  return p_from + make_interval(mins => p_minutes);   -- closed for 2 months: plain clock
end;
$$;

-- ---------------------------------------------------------------- capacity
create function private.active_for_capacity(s public.order_status)
returns boolean
language sql
immutable
security invoker
set search_path = ''
as $$
  select s not in ('declined', 'expired', 'quote_declined', 'quote_expired', 'no_show',
                   'hold_declined', 'reservation_expired', 'cancelled_by_customer', 'cancelled_by_partner');
$$;

create function private.booked_qty(p_service uuid, p_day date)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(oi.qty), 0)
  from public.order_items oi join public.orders o on o.id = oi.order_id
  where oi.service_id = p_service
    and coalesce(o.revised_ready_date, o.promised_ready_date) = p_day
    and private.active_for_capacity(o.status);
$$;

create function private.capacity_on(p_service uuid, p_day date)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select co.capacity from public.capacity_overrides co where co.service_id = s.id and co.day = p_day),
    (select co.capacity from public.capacity_overrides co
     where co.partner_id = s.partner_id and co.service_id is null and co.day = p_day),
    s.daily_capacity)
  from public.services s where s.id = p_service;
$$;

-- First day the shop can have this ready: from the drop-off day + turnaround,
-- skipping holidays and closed days, on which the service still has room.
-- A day with nothing booked takes any quantity (a big order is not refused).
create function private.earliest_ready_date(p_service uuid, p_from date, p_qty numeric default 1)
returns date
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  s public.services%rowtype;
  d date;
  cap integer;
  booked numeric;
begin
  select * into s from public.services where id = p_service and active;
  if s.id is null or not (private.is_live_shop(s.partner_id) or private.has_shop_permission(s.partner_id, 'view_shop')) then
    raise exception 'unknown service' using errcode = 'P0001';
  end if;
  d := greatest(coalesce(p_from, private.today_ist()), private.today_ist()) + s.turnaround_days;
  for i in 0..180 loop
    if private.is_open_day(s.partner_id, d) then
      cap := private.capacity_on(s.id, d);
      booked := private.booked_qty(s.id, d);
      if cap > 0 and (booked = 0 or booked + p_qty <= cap) then
        return d;
      end if;
    end if;
    d := d + 1;
  end loop;
  return null;
end;
$$;

-- ---------------------------------------------------------------- transitions
create table private.order_transitions (
  flow public.flow_type not null,
  from_status public.order_status not null,
  to_status public.order_status not null,
  actor text not null check (actor in ('customer', 'shop', 'system', 'admin', 'internal')),
  primary key (flow, from_status, to_status, actor)
);
comment on table private.order_transitions is
  'Allowed status moves per flow and actor. "internal" moves happen only inside RPCs (quotes, receipts, tokens).';

insert into private.order_transitions (flow, from_status, to_status, actor)
select f::public.flow_type, fr::public.order_status, t::public.order_status, a
from (values
  -- Flow A: custom order
  ('custom_order', 'requested', 'accepted', 'shop'),
  ('custom_order', 'requested', 'declined', 'shop'),
  ('custom_order', 'requested', 'expired', 'system'),
  ('custom_order', 'accepted', 'quoted', 'internal'),
  ('custom_order', 'change_requested', 'quoted', 'internal'),
  ('custom_order', 'quoted', 'quoted', 'internal'),
  ('custom_order', 'quoted', 'change_requested', 'internal'),
  ('custom_order', 'quoted', 'confirmed', 'internal'),
  ('custom_order', 'quoted', 'quote_declined', 'internal'),
  ('custom_order', 'quoted', 'quote_expired', 'system'),
  ('custom_order', 'confirmed', 'measuring', 'shop'),
  ('custom_order', 'confirmed', 'in_progress', 'shop'),
  ('custom_order', 'measuring', 'in_progress', 'shop'),
  ('custom_order', 'in_progress', 'trial_ready', 'shop'),
  ('custom_order', 'trial_ready', 'alteration_after_trial', 'shop'),
  ('custom_order', 'alteration_after_trial', 'in_progress', 'shop'),
  ('custom_order', 'alteration_after_trial', 'ready', 'shop'),
  ('custom_order', 'trial_ready', 'ready', 'shop'),
  ('custom_order', 'in_progress', 'ready', 'shop'),
  ('custom_order', 'ready', 'delivered', 'internal'),
  ('custom_order', 'delivered', 'completed', 'customer'),
  ('custom_order', 'delivered', 'completed', 'system'),
  ('custom_order', 'delivered', 'disputed', 'customer'),
  ('custom_order', 'disputed', 'resolved', 'admin'),
  ('custom_order', 'resolved', 'completed', 'admin'),
  ('custom_order', 'resolved', 'completed', 'system'),
  ('custom_order', 'requested', 'cancelled_by_customer', 'customer'),
  ('custom_order', 'accepted', 'cancelled_by_customer', 'customer'),
  ('custom_order', 'quoted', 'cancelled_by_customer', 'customer'),
  ('custom_order', 'change_requested', 'cancelled_by_customer', 'customer'),
  ('custom_order', 'confirmed', 'cancelled_by_customer', 'customer'),
  ('custom_order', 'accepted', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'quoted', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'change_requested', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'confirmed', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'measuring', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'in_progress', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'trial_ready', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'alteration_after_trial', 'cancelled_by_partner', 'shop'),
  ('custom_order', 'ready', 'cancelled_by_partner', 'shop'),
  -- Flow B: quick job
  ('quick_job', 'requested', 'accepted', 'shop'),
  ('quick_job', 'requested', 'declined', 'shop'),
  ('quick_job', 'requested', 'expired', 'system'),
  ('quick_job', 'accepted', 'received', 'internal'),
  ('quick_job', 'accepted', 'no_show', 'shop'),
  ('quick_job', 'accepted', 'no_show', 'system'),
  ('quick_job', 'received', 'in_progress', 'shop'),
  ('quick_job', 'received', 'ready', 'shop'),
  ('quick_job', 'in_progress', 'ready', 'shop'),
  ('quick_job', 'ready', 'delivered', 'internal'),
  ('quick_job', 'delivered', 'completed', 'customer'),
  ('quick_job', 'delivered', 'completed', 'system'),
  ('quick_job', 'delivered', 'disputed', 'customer'),
  ('quick_job', 'disputed', 'resolved', 'admin'),
  ('quick_job', 'resolved', 'completed', 'admin'),
  ('quick_job', 'resolved', 'completed', 'system'),
  ('quick_job', 'requested', 'cancelled_by_customer', 'customer'),
  ('quick_job', 'accepted', 'cancelled_by_customer', 'customer'),
  ('quick_job', 'accepted', 'cancelled_by_partner', 'shop'),
  ('quick_job', 'received', 'cancelled_by_partner', 'shop'),
  ('quick_job', 'in_progress', 'cancelled_by_partner', 'shop'),
  ('quick_job', 'ready', 'cancelled_by_partner', 'shop'),
  -- Flow C: catalogue hold
  ('catalogue', 'hold_requested', 'reserved', 'shop'),
  ('catalogue', 'hold_requested', 'hold_declined', 'shop'),
  ('catalogue', 'hold_requested', 'reservation_expired', 'system'),
  ('catalogue', 'awaiting_token', 'reserved', 'internal'),
  ('catalogue', 'awaiting_token', 'reservation_expired', 'system'),
  ('catalogue', 'reserved', 'collected', 'shop'),
  ('catalogue', 'reserved', 'reservation_expired', 'system'),
  ('catalogue', 'collected', 'completed', 'shop'),
  ('catalogue', 'collected', 'completed', 'system'),
  ('catalogue', 'hold_requested', 'cancelled_by_customer', 'customer'),
  ('catalogue', 'awaiting_token', 'cancelled_by_customer', 'customer'),
  ('catalogue', 'reserved', 'cancelled_by_customer', 'customer'),
  ('catalogue', 'awaiting_token', 'cancelled_by_partner', 'shop'),
  ('catalogue', 'reserved', 'cancelled_by_partner', 'shop')
) as v(f, fr, t, a);

-- The caller's EMP code at this shop (for the history), if any.
create function private.my_employee_code(p_partner uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select employee_code from public.partner_members
  where partner_id = p_partner and user_id = (select auth.uid()) and status = 'active';
$$;

-- Applies a move that has already been checked: status, timestamps, history.
create function private.apply_transition(p_order uuid, p_to public.order_status, p_actor text, p_note text, p_kind text default 'status')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order;
  update public.orders set
    status = p_to,
    status_note = case when p_to in ('declined', 'hold_declined', 'no_show', 'cancelled_by_customer', 'cancelled_by_partner', 'disputed')
                       then p_note else status_note end,
    respond_by = case when p_to in ('requested', 'hold_requested') then respond_by end,
    hold_expires_at = case
      when p_to = 'reserved' then coalesce(o.slot_end, now() + interval '24 hours')
      when p_to = 'awaiting_token' then hold_expires_at
      else null end,
    delivered_at = case when p_to = 'delivered' then now() else delivered_at end,
    completed_at = case when p_to = 'completed' then now() else completed_at end,
    cancelled_at = case when p_to in ('cancelled_by_customer', 'cancelled_by_partner') then now() else cancelled_at end
  where id = p_order;
  insert into public.order_events (order_id, kind, from_status, to_status, actor_id, actor_role, employee_code, note)
  values (p_order, p_kind, o.status, p_to, (select auth.uid()),
          case when p_actor = 'internal' then
            case when o.customer_id = (select auth.uid()) then 'customer'
                 when (select auth.uid()) is null then 'system' else 'shop' end
          else p_actor end,
          case when p_actor in ('shop', 'internal') then private.my_employee_code(o.partner_id) end,
          p_note);
end;
$$;

create function private.check_move(o public.orders, p_to public.order_status, p_actor text)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from private.order_transitions t
                 where t.flow = o.flow_type and t.from_status = o.status and t.to_status = p_to and t.actor = p_actor) then
    raise exception 'cannot move order % from % to % as %', o.code, o.status, p_to, p_actor using errcode = 'P0001';
  end if;
end;
$$;

-- Who is acting on this order: its customer, its shop (with the permission the
-- move needs), an admin, or the system (cron, no user).
create function private.order_actor(o public.orders)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    return 'system';
  elsif o.customer_id = (select auth.uid()) then
    return 'customer';
  elsif private.has_shop_permission(o.partner_id,
          case when o.status in ('requested', 'hold_requested') then 'respond_requests' else 'update_orders' end) then
    return 'shop';
  elsif coalesce(private.is_super_admin(), false) then
    return 'admin';
  end if;
  return null;
end;
$$;

-- ---------------------------------------------------------------- RPCs
-- The generic move: accept, decline, start work, mark ready, cancel...
create function private.transition_order(p_order uuid, p_to public.order_status, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_actor text;
begin
  select * into o from public.orders where id = p_order for update;
  if o.id is null then
    raise exception 'unknown order' using errcode = 'P0001';
  end if;
  v_actor := private.order_actor(o);
  if v_actor is null then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform private.check_move(o, p_to, v_actor);
  if p_to in ('declined', 'hold_declined', 'no_show', 'cancelled_by_customer', 'cancelled_by_partner', 'disputed')
     and coalesce(length(btrim(p_note)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  perform private.apply_transition(p_order, p_to, v_actor, p_note);
end;
$$;

create function private.next_order_code(p_city smallint)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_yymm text := to_char(now() at time zone 'Asia/Kolkata', 'YYMM');
  v_no integer;
  v_prefix text;
begin
  select code into v_prefix from public.cities where id = p_city;
  insert into private.order_code_counters as c (city_id, yymm, last_no) values (p_city, v_yymm, 1)
  on conflict (city_id, yymm) do update set last_no = c.last_no + 1
  returning last_no into v_no;
  return v_prefix || '-' || v_yymm || '-' || lpad(v_no::text, 4, '0');
end;
$$;

-- Customer sends a request (Flow A or B).
--   p_items: [{"service_id": "...", "qty": 2, "weight_g": 3000,
--              "measurement_set_id": "...", "notes": "..."}]
-- Ready date: filled from capacity when null; the customer may pick a later
-- date, an earlier one only with express (if the shop and service allow it).
create function private.create_order_request(
  p_partner uuid, p_items jsonb, p_family_member uuid default null,
  p_mode public.order_mode default 'shop_visit', p_slot_start timestamptz default null,
  p_slot_end timestamptz default null, p_ready_date date default null, p_notes text default null,
  p_express boolean default false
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
                             promised_ready_date, amount_estimated_paise, commission_rate_bps, notes)
  values (private.next_order_code(p.city_id), p.city_id, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'),
          p_partner, p_family_member, v_flow, v_category, 'requested', p_mode, p_express, p_slot_start, p_slot_end,
          private.add_open_minutes(p_partner, now(), v_cfg.request_reply_minutes),
          v_ready, case when v_quote_only then null else v_estimate end,
          coalesce(private.commission_rate_on(p_partner, private.today_ist()), 1000), p_notes)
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

-- Customer holds a catalogue item for a visit slot (Flow C). No returns.
-- Shop's rule (or the item's): no-payment holds wait for the shop to confirm;
-- token holds wait for the token, paid to the shop's UPI.
create function private.create_catalogue_hold(
  p_item uuid, p_qty numeric, p_slot_start timestamptz, p_slot_end timestamptz,
  p_family_member uuid default null, p_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_name text;
  ci public.catalogue_items%rowtype;
  p public.partners%rowtype;
  v_policy public.hold_policy;
  v_token bigint;
  v_status public.order_status;
  v_cfg public.app_config%rowtype;
  v_id uuid;
begin
  select display_name into v_name from public.profiles where id = v_user and phone is not null;
  if not found then
    raise exception 'verify your mobile number first' using errcode = 'P0001';
  end if;
  select * into ci from public.catalogue_items where id = p_item and active and stock_status <> 'out';
  if ci.id is null then
    raise exception 'this item is not available' using errcode = 'P0001';
  end if;
  select * into p from public.partners where id = ci.partner_id and status = 'live' and accepting_requests for update;
  if p.id is null then
    raise exception 'this shop is not taking holds right now' using errcode = 'P0001';
  end if;
  if p_qty is null or p_qty <= 0 or p_qty > 100 then
    raise exception 'quantity must be between 0 and 100' using errcode = 'P0001';
  end if;
  if p_slot_start is null or p_slot_end is null or p_slot_start < now() or p_slot_end <= p_slot_start
     or p_slot_start > now() + interval '14 days' then
    raise exception 'choose when you will come, within the next 14 days' using errcode = 'P0001';
  end if;
  if p_family_member is not null and not exists (
      select 1 from public.family_members where id = p_family_member and customer_id = v_user) then
    raise exception 'unknown family member' using errcode = 'P0001';
  end if;

  v_policy := coalesce(ci.hold_policy, p.hold_policy);
  v_token := case when v_policy = 'token_required' then coalesce(ci.token_paise, p.token_paise) end;
  v_status := case when v_policy = 'token_required' then 'awaiting_token' else 'hold_requested' end;
  select * into v_cfg from public.app_config where id = 1;

  insert into public.orders (code, city_id, customer_id, customer_name, partner_id, family_member_id, flow_type,
                             category_id, status, mode, slot_start, slot_end, respond_by, hold_expires_at,
                             amount_estimated_paise, token_paise, commission_rate_bps, notes)
  values (private.next_order_code(p.city_id), p.city_id, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'),
          p.id, p_family_member, 'catalogue', ci.category_id, v_status, 'shop_visit', p_slot_start, p_slot_end,
          case when v_status = 'hold_requested' then private.add_open_minutes(p.id, now(), v_cfg.request_reply_minutes) end,
          case when v_status = 'awaiting_token' then now() + make_interval(mins => v_cfg.token_confirm_minutes) end,
          (ci.price_paise * p_qty)::bigint, v_token,
          coalesce(private.commission_rate_on(p.id, private.today_ist()), 1000), p_notes)
  returning id into v_id;
  insert into public.order_items (order_id, catalogue_item_id, label, qty, unit_price_paise)
  values (v_id, ci.id, ci.name, p_qty, ci.price_paise);
  insert into public.order_events (order_id, kind, to_status, actor_id, actor_role)
  values (v_id, 'created', v_status, v_user, 'customer');
  return v_id;
end;
$$;

-- What the customer needs to pay the token: the shop's UPI id and amount.
-- Only for the customer's own order while it is awaiting the token.
create function private.get_token_payment(p_order uuid)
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
  select * into o from public.orders where id = p_order and customer_id = (select auth.uid());
  if o.id is null or o.status <> 'awaiting_token' then
    raise exception 'no token is due on this order' using errcode = 'P0001';
  end if;
  select pp.upi_id, pa.shop_name into v_upi, v_shop
  from public.partner_private pp join public.partners pa on pa.id = pp.partner_id where pp.partner_id = o.partner_id;
  if v_upi is null then
    raise exception 'the shop has not set up UPI; contact the shop' using errcode = 'P0001';
  end if;
  return jsonb_build_object('upi_id', v_upi, 'payee_name', v_shop, 'amount_paise', o.token_paise,
                            'order_code', o.code, 'pay_by', o.hold_expires_at);
end;
$$;

create function private.mark_token_received(p_order uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'update_orders');
  perform private.check_move(o, 'reserved', 'internal');
  update public.orders set token_received_at = now() where id = p_order;
  perform private.apply_transition(p_order, 'reserved', 'internal', 'token received', 'token');
end;
$$;

-- Shop sends (or re-sends) a quote for a custom order. Valid 24 h by default.
create function private.send_quote(
  p_order uuid, p_line_items jsonb, p_total_paise bigint, p_ready_date date,
  p_advance_paise bigint default 0, p_note text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_id uuid;
  v_hours smallint;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'send_quotes');
  perform private.check_move(o, 'quoted', 'internal');
  if p_ready_date < private.today_ist() then
    raise exception 'the ready date has passed' using errcode = 'P0001';
  end if;
  select quote_valid_hours into v_hours from public.app_config where id = 1;
  update public.quotes set status = 'superseded' where order_id = p_order and status = 'sent';
  insert into public.quotes (order_id, version, line_items, total_paise, advance_paise, ready_date, valid_until, note, created_by)
  values (p_order, coalesce((select max(version) from public.quotes where order_id = p_order), 0) + 1,
          p_line_items, p_total_paise, coalesce(p_advance_paise, 0), p_ready_date,
          now() + make_interval(hours => v_hours), p_note, (select auth.uid()))
  returning id into v_id;
  perform private.apply_transition(p_order, 'quoted', 'internal', p_note, 'quote');
  return v_id;
end;
$$;

-- Customer answers a quote: accept, ask for changes, or decline.
create function private.answer_quote(p_quote uuid, p_answer text, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  q public.quotes%rowtype;
  o public.orders%rowtype;
begin
  select * into q from public.quotes where id = p_quote for update;
  select * into o from public.orders where id = q.order_id for update;
  if o.customer_id is distinct from (select auth.uid()) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if q.status <> 'sent' or o.status <> 'quoted' then
    raise exception 'this quote is no longer open' using errcode = 'P0001';
  end if;
  if q.valid_until < now() then
    raise exception 'this quote has expired; ask the shop for a new one' using errcode = 'P0001';
  end if;
  if p_answer = 'accept' then
    update public.quotes set status = 'accepted' where id = p_quote;
    update public.orders set accepted_quote_id = q.id, amount_estimated_paise = q.total_paise,
                             promised_ready_date = q.ready_date, revised_ready_date = null
    where id = o.id;
    perform private.apply_transition(o.id, 'confirmed', 'internal', p_note, 'quote');
  elsif p_answer = 'change' then
    if coalesce(length(btrim(p_note)), 0) < 2 then
      raise exception 'say what should change' using errcode = 'P0001';
    end if;
    update public.quotes set status = 'change_requested' where id = p_quote;
    perform private.apply_transition(o.id, 'change_requested', 'internal', p_note, 'quote');
  elsif p_answer = 'decline' then
    update public.quotes set status = 'declined' where id = p_quote;
    perform private.apply_transition(o.id, 'quote_declined', 'internal', p_note, 'quote');
  else
    raise exception 'answer must be accept, change or decline' using errcode = 'P0001';
  end if;
end;
$$;

-- Quick job: the shop records what it received and the final amount. More
-- than over_estimate_pct (15 %) above the estimate needs the customer's OK.
-- Returns 'received' or 'approval_needed'.
create function private.record_receipt(p_order uuid, p_final_paise bigint, p_note text default null)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_pct smallint;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'update_orders');
  perform private.check_move(o, 'received', 'internal');
  if p_final_paise is null or p_final_paise < 0 then
    raise exception 'enter the final amount' using errcode = 'P0001';
  end if;
  select over_estimate_pct into v_pct from public.app_config where id = 1;
  update public.orders set amount_final_paise = p_final_paise, final_approved_at = null,
                           final_approval_requested_at = null
  where id = p_order;
  if o.amount_estimated_paise is not null
     and p_final_paise * 100 > o.amount_estimated_paise * (100 + v_pct) then
    if coalesce(length(btrim(p_note)), 0) < 2 then
      raise exception 'explain why the amount is higher than the estimate' using errcode = 'P0001';
    end if;
    update public.orders set final_approval_requested_at = now() where id = p_order;
    insert into public.order_events (order_id, kind, from_status, to_status, actor_id, actor_role, employee_code, note)
    values (p_order, 'amount', o.status, o.status, (select auth.uid()), 'shop', private.my_employee_code(o.partner_id),
            'final ' || p_final_paise || ' paise needs approval: ' || p_note);
    return 'approval_needed';
  end if;
  perform private.apply_transition(p_order, 'received', 'internal', p_note);
  return 'received';
end;
$$;

create function private.approve_final_amount(p_order uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order for update;
  if o.customer_id is distinct from (select auth.uid()) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if o.final_approval_requested_at is null or o.status <> 'accepted' then
    raise exception 'nothing to approve' using errcode = 'P0001';
  end if;
  update public.orders set final_approved_at = now() where id = p_order;
  perform private.apply_transition(p_order, 'received', 'internal', 'customer approved the final amount', 'amount');
end;
$$;

-- Shop hands over the order and records what was paid.
create function private.deliver_order(p_order uuid, p_amount_paid_paise bigint, p_payment_mode text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'update_orders');
  perform private.check_move(o, 'delivered', 'internal');
  if p_amount_paid_paise is null or p_amount_paid_paise < 0 then
    raise exception 'enter the amount collected' using errcode = 'P0001';
  end if;
  update public.orders set amount_paid_paise = p_amount_paid_paise, payment_mode = p_payment_mode, paid_at = now(),
                           amount_final_paise = coalesce(amount_final_paise, p_amount_paid_paise)
  where id = p_order;
  perform private.apply_transition(p_order, 'delivered', 'internal', null);
end;
$$;

-- Shop moves the ready date (reason required; the customer is told; it
-- counts against on-time %).
create function private.revise_ready_date(p_order uuid, p_new_date date, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'update_orders');
  if o.status not in ('accepted', 'confirmed', 'measuring', 'in_progress', 'trial_ready', 'alteration_after_trial', 'received') then
    raise exception 'the ready date cannot change now' using errcode = 'P0001';
  end if;
  if coalesce(length(btrim(p_reason)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  if p_new_date < private.today_ist() then
    raise exception 'the new date has passed' using errcode = 'P0001';
  end if;
  update public.orders set revised_ready_date = p_new_date, revision_count = revision_count + 1 where id = p_order;
  insert into public.order_events (order_id, kind, from_status, to_status, actor_id, actor_role, employee_code, note)
  values (p_order, 'date_revised', o.status, o.status, (select auth.uid()), 'shop', private.my_employee_code(o.partner_id),
          to_char(p_new_date, 'YYYY-MM-DD') || ': ' || p_reason);
end;
$$;

-- Owner undoes a staff member's last status change within staff_revert_minutes.
create function private.revert_last_status(p_order uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  e public.order_events%rowtype;
  v_minutes smallint;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'manage_staff');
  select * into e from public.order_events where order_id = p_order and kind = 'status' order by id desc limit 1;
  select staff_revert_minutes into v_minutes from public.app_config where id = 1;
  if e.id is null or e.actor_role <> 'shop' or e.to_status <> o.status
     or e.created_at < now() - make_interval(mins => v_minutes) then
    raise exception 'only a recent staff status change can be undone' using errcode = 'P0001';
  end if;
  if coalesce(length(btrim(p_reason)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  update public.orders set status = e.from_status,
    cancelled_at = case when e.to_status in ('cancelled_by_partner') then null else cancelled_at end,
    status_note = case when e.to_status in ('declined', 'no_show', 'cancelled_by_partner') then null else status_note end
  where id = p_order;
  insert into public.order_events (order_id, kind, from_status, to_status, actor_id, actor_role, employee_code, note)
  values (p_order, 'revert', o.status, e.from_status, (select auth.uid()), 'shop', private.my_employee_code(o.partner_id), p_reason);
end;
$$;

-- The customer's mobile, for shop staff allowed to see it, while the order is
-- open and for 7 days after it ends.
create function private.get_customer_phone(p_order uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_phone text;
begin
  select * into o from public.orders where id = p_order;
  perform private.require_perm(o.partner_id, 'see_customer_phone');
  if coalesce(o.completed_at, o.cancelled_at, now()) < now() - interval '7 days' then
    raise exception 'contact details are hidden 7 days after an order ends' using errcode = 'P0001';
  end if;
  select phone into v_phone from public.profiles where id = o.customer_id;
  return v_phone;
end;
$$;

-- Customers (and the shop) can share measurements for an order in one step.
-- (Plain measurement_shares insert also works; this is a convenience.)

-- ---------------------------------------------------------------- RLS
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.quotes enable row level security;
alter table public.order_events enable row level security;
alter table public.order_media enable row level security;

create function private.can_see_order(p_order uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.orders o
    where o.id = p_order
      and (o.customer_id = (select auth.uid())
           or private.has_shop_permission(o.partner_id, 'view_orders')
           or private.is_admin()));
$$;
revoke execute on function private.can_see_order(uuid) from public;
grant execute on function private.can_see_order(uuid) to authenticated;

create policy "Orders: own, own shop, or admin" on public.orders for select to authenticated
  using (customer_id = (select auth.uid())
         or (select private.has_shop_permission(partner_id, 'view_orders'))
         or (select private.is_admin()));
create policy "Order items follow the order" on public.order_items for select to authenticated
  using ((select private.can_see_order(order_id)));
create policy "Quotes follow the order" on public.quotes for select to authenticated
  using ((select private.can_see_order(order_id)));
create policy "Order history follows the order" on public.order_events for select to authenticated
  using ((select private.can_see_order(order_id)));
create policy "Order photos follow the order" on public.order_media for select to authenticated
  using ((select private.can_see_order(order_id)));
create policy "Customers add reference photos; shops add stage photos" on public.order_media for insert to authenticated
  with check (
    uploaded_by = (select auth.uid())
    and exists (select 1 from public.orders o where o.id = order_id and (
      (o.customer_id = (select auth.uid()) and stage = 'reference')
      or (private.has_shop_permission(o.partner_id, 'update_orders') and stage <> 'reference'))));

revoke all on table public.orders, public.order_items, public.quotes, public.order_events, public.order_media from anon, authenticated;
grant select on table public.orders, public.order_items, public.quotes, public.order_events, public.order_media to authenticated;
grant insert (order_id, stage, storage_path) on table public.order_media to authenticated;

-- private helpers called by policies need execute; the rest stay closed.
revoke execute on function private.today_ist(), private.is_open_day(uuid, date),
  private.add_open_minutes(uuid, timestamptz, integer), private.booked_qty(uuid, date),
  private.capacity_on(uuid, date), private.my_employee_code(uuid),
  private.apply_transition(uuid, public.order_status, text, text, text),
  private.check_move(public.orders, public.order_status, text), private.order_actor(public.orders),
  private.next_order_code(smallint)
  from public, anon, authenticated;

-- ---------------------------------------------------------------- API wrappers
-- public.<rpc> = security invoker wrapper; private.<rpc> = the implementation.
create function public.earliest_ready_date(p_service uuid, p_from date default null, p_qty numeric default 1)
returns date language sql stable security invoker set search_path = ''
begin atomic select private.earliest_ready_date(p_service, p_from, p_qty); end;

create function public.transition_order(p_order uuid, p_to public.order_status, p_note text default null)
returns void language sql security invoker set search_path = ''
begin atomic select private.transition_order(p_order, p_to, p_note); end;

create function public.create_order_request(
  p_partner uuid, p_items jsonb, p_family_member uuid default null,
  p_mode public.order_mode default 'shop_visit', p_slot_start timestamptz default null,
  p_slot_end timestamptz default null, p_ready_date date default null, p_notes text default null,
  p_express boolean default false)
returns uuid language sql security invoker set search_path = ''
begin atomic
  select private.create_order_request(p_partner, p_items, p_family_member, p_mode, p_slot_start, p_slot_end,
                                      p_ready_date, p_notes, p_express);
end;

create function public.create_catalogue_hold(
  p_item uuid, p_qty numeric, p_slot_start timestamptz, p_slot_end timestamptz,
  p_family_member uuid default null, p_notes text default null)
returns uuid language sql security invoker set search_path = ''
begin atomic select private.create_catalogue_hold(p_item, p_qty, p_slot_start, p_slot_end, p_family_member, p_notes); end;

create function public.get_token_payment(p_order uuid)
returns jsonb language sql stable security invoker set search_path = ''
begin atomic select private.get_token_payment(p_order); end;

create function public.mark_token_received(p_order uuid)
returns void language sql security invoker set search_path = ''
begin atomic select private.mark_token_received(p_order); end;

create function public.send_quote(p_order uuid, p_line_items jsonb, p_total_paise bigint, p_ready_date date,
                                  p_advance_paise bigint default 0, p_note text default null)
returns uuid language sql security invoker set search_path = ''
begin atomic select private.send_quote(p_order, p_line_items, p_total_paise, p_ready_date, p_advance_paise, p_note); end;

create function public.answer_quote(p_quote uuid, p_answer text, p_note text default null)
returns void language sql security invoker set search_path = ''
begin atomic select private.answer_quote(p_quote, p_answer, p_note); end;

create function public.record_receipt(p_order uuid, p_final_paise bigint, p_note text default null)
returns text language sql security invoker set search_path = ''
begin atomic select private.record_receipt(p_order, p_final_paise, p_note); end;

create function public.approve_final_amount(p_order uuid)
returns void language sql security invoker set search_path = ''
begin atomic select private.approve_final_amount(p_order); end;

create function public.deliver_order(p_order uuid, p_amount_paid_paise bigint, p_payment_mode text)
returns void language sql security invoker set search_path = ''
begin atomic select private.deliver_order(p_order, p_amount_paid_paise, p_payment_mode); end;

create function public.revise_ready_date(p_order uuid, p_new_date date, p_reason text)
returns void language sql security invoker set search_path = ''
begin atomic select private.revise_ready_date(p_order, p_new_date, p_reason); end;

create function public.revert_last_status(p_order uuid, p_reason text)
returns void language sql security invoker set search_path = ''
begin atomic select private.revert_last_status(p_order, p_reason); end;

create function public.get_customer_phone(p_order uuid)
returns text language sql stable security invoker set search_path = ''
begin atomic select private.get_customer_phone(p_order); end;

do $$
declare
  f text;
  impl text[] := array[
    'transition_order(uuid, public.order_status, text)',
    'create_order_request(uuid, jsonb, uuid, public.order_mode, timestamptz, timestamptz, date, text, boolean)',
    'create_catalogue_hold(uuid, numeric, timestamptz, timestamptz, uuid, text)',
    'get_token_payment(uuid)', 'mark_token_received(uuid)',
    'send_quote(uuid, jsonb, bigint, date, bigint, text)', 'answer_quote(uuid, text, text)',
    'record_receipt(uuid, bigint, text)', 'approve_final_amount(uuid)',
    'deliver_order(uuid, bigint, text)', 'revise_ready_date(uuid, date, text)',
    'revert_last_status(uuid, text)', 'get_customer_phone(uuid)'];
begin
  foreach f in array impl loop
    execute format('revoke execute on function private.%s from public, anon', f);
    execute format('grant execute on function private.%s to authenticated', f);
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
  -- The ready-date preview works before sign-in too (shop profile page).
  execute 'revoke execute on function private.earliest_ready_date(uuid, date, numeric) from public';
  execute 'grant execute on function private.earliest_ready_date(uuid, date, numeric) to anon, authenticated';
  execute 'revoke execute on function public.earliest_ready_date(uuid, date, numeric) from public';
  execute 'grant execute on function public.earliest_ready_date(uuid, date, numeric) to anon, authenticated';
end;
$$;
