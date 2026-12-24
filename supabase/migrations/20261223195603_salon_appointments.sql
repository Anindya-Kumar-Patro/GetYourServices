-- Section 6 step 1: hair salons and beauty parlours, booked by time slot.
-- Plan: docs/sections/SECTION_6.md (answers 2026-12-23/24).
--
--   * Beauty categories (hair, skin, spa, nails, makeup, grooming), flow
--     'appointment'. Tailoring stays in the database; app_config
--     .visible_verticals says what the app shows (beauty for now).
--   * Services gain a description, a duration and men / women / unisex.
--   * Shops gain seats (bookings per slot) and their own slot interval.
--   * free_slots(): hours, holidays, seats, bookings and blocked time.
--   * book_appointment(): confirmed at once. The shop row is locked while
--     the slot is checked again, so two people can't take the last seat.
--   * Offers: the salon's own offers and Dwaartak coupon codes the salon
--     accepts (the salon carries the discount). One per booking; the terms
--     are frozen on the order and the bill uses them.
--   * Reschedule / cancel (free until 2 h before; later cancels are allowed
--     but flagged), arrived, done with the amount paid, no-show (from 15 min
--     after the start), reminders 2 h before, system no-show and completion.
-- Appointments are orders (flow_type 'appointment'), so chat, notifications,
-- "What to pay" and admin orders work for them as they are.

-- ---------------------------------------------------------------- what the app shows
alter table public.app_config
  add column visible_verticals text[] not null default '{beauty}'
    check (cardinality(visible_verticals) > 0 and visible_verticals <@ array['clothing', 'beauty']::text[]),
  add column free_cancel_minutes smallint not null default 120 check (free_cancel_minutes between 0 and 1440),
  add column no_show_after_minutes smallint not null default 15 check (no_show_after_minutes between 5 and 120),
  add column booking_days_ahead smallint not null default 14 check (booking_days_ahead between 1 and 60);
comment on column public.app_config.visible_verticals is
  'Which kinds of shop the apps show. Tailoring (clothing) is hidden from 2026-12-24; its code and data stay.';

-- ---------------------------------------------------------------- categories
-- TODO(l10n-review): Odia/Hindi names are machine drafts.
insert into public.service_categories (slug, vertical, name, flow_types, icon, sort) values
  ('hair',     'beauty', '{"en": "Hair", "or": "କେଶ", "hi": "बाल"}', '{appointment}', 'hair', 101),
  ('skin',     'beauty', '{"en": "Skin", "or": "ଚର୍ମ", "hi": "स्किन"}', '{appointment}', 'skin', 102),
  ('spa',      'beauty', '{"en": "Spa & massage", "or": "ସ୍ପା ଓ ମାଲିସ୍", "hi": "स्पा और मसाज"}', '{appointment}', 'spa', 103),
  ('nails',    'beauty', '{"en": "Nails", "or": "ନଖ", "hi": "नेल्स"}', '{appointment}', 'nails', 104),
  ('makeup',   'beauty', '{"en": "Makeup", "or": "ମେକଅପ୍", "hi": "मेकअप"}', '{appointment}', 'makeup', 105),
  ('grooming', 'beauty', '{"en": "Men''s grooming", "or": "ପୁରୁଷଙ୍କ ଗ୍ରୁମିଂ", "hi": "पुरुषों की ग्रूमिंग"}', '{appointment}', 'grooming', 106);

-- ---------------------------------------------------------------- services
alter table public.services
  add column description text check (length(btrim(description)) between 1 and 500),
  add column duration_min smallint check (duration_min between 5 and 480 and duration_min % 5 = 0),
  add column audience text check (audience in ('women', 'men', 'unisex')),
  add constraint services_appointment_fields check (
    flow_type <> 'appointment'
    or (duration_min is not null and audience is not null and custom_name is not null
        and pricing_mode in ('fixed', 'from')));
comment on column public.services.duration_min is 'Appointments: how long the service takes (5-minute steps).';
comment on column public.services.audience is 'Appointments: women / men / unisex (filter and label).';

-- Appointment services don't use ready dates or daily capacity (seats do).
create function private.services_appointment_defaults()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.flow_type = 'appointment' then
    new.turnaround_days := 0;
    new.daily_capacity := 1000;
    new.express_allowed := false;
  end if;
  return new;
end;
$$;
revoke execute on function private.services_appointment_defaults() from public, anon, authenticated;
create trigger services_appointment_defaults before insert or update on public.services
for each row execute function private.services_appointment_defaults();

-- A new duration is a new version too (bookings keep the length they were
-- made with). Named to fire after services_validate, which sets the version
-- from the price (triggers fire in name order).
create function private.services_duration_version()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.duration_min is distinct from old.duration_min then
    new.version := greatest(new.version, old.version + 1);
  end if;
  return new;
end;
$$;
revoke execute on function private.services_duration_version() from public, anon, authenticated;
create trigger services_validate_duration before update on public.services
for each row execute function private.services_duration_version();

grant insert (description, duration_min, audience), update (description, duration_min, audience)
  on table public.services to authenticated;

-- ---------------------------------------------------------------- shop settings
alter table public.partners
  add column seats smallint not null default 1 check (seats between 1 and 50),
  add column slot_step_min smallint not null default 30 check (slot_step_min between 5 and 240 and slot_step_min % 5 = 0);
comment on column public.partners.seats is 'Appointments: how many customers the salon serves at the same time.';
comment on column public.partners.slot_step_min is 'Appointments: start times every N minutes from opening (the salon chooses).';

create function private.set_booking_settings(p_partner uuid, p_seats integer, p_slot_step_min integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_perm(p_partner, 'edit_hours');
  if p_seats is null or p_seats not between 1 and 50 then
    raise exception 'seats must be 1 to 50' using errcode = 'P0001';
  end if;
  if p_slot_step_min is null or p_slot_step_min not between 5 and 240 or p_slot_step_min % 5 <> 0 then
    raise exception 'the slot interval must be 5 to 240 minutes, in steps of 5' using errcode = 'P0001';
  end if;
  update public.partners set seats = p_seats, slot_step_min = p_slot_step_min where id = p_partner;
end;
$$;

-- ---------------------------------------------------------------- blocked time
create table public.appointment_blocks (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  seats smallint check (seats between 1 and 50),        -- null = the whole salon
  note text check (length(note) <= 120),               -- "walk-in", "lunch"; never customer details
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  check (ends_at > starts_at and ends_at <= starts_at + interval '24 hours')
);
comment on table public.appointment_blocks is 'Time the salon takes out of booking (walk-ins, breaks). Written by block_time().';
create index appointment_blocks_partner_idx on public.appointment_blocks (partner_id, starts_at);
alter table public.appointment_blocks enable row level security;
create policy "Shop members and admins read blocked time" on public.appointment_blocks for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_orders')) or (select private.is_admin()));
revoke all on table public.appointment_blocks from anon, authenticated;
grant select on table public.appointment_blocks to authenticated;

create function private.block_time(p_partner uuid, p_start timestamptz, p_end timestamptz,
                                   p_seats integer default null, p_note text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  perform private.require_perm(p_partner, 'update_orders');
  if p_start is null or p_end is null or p_end <= p_start or p_end > p_start + interval '24 hours' then
    raise exception 'choose a start and an end on the same day' using errcode = 'P0001';
  end if;
  if p_end < now() then
    raise exception 'that time has passed' using errcode = 'P0001';
  end if;
  insert into public.appointment_blocks (partner_id, starts_at, ends_at, seats, note, created_by)
  values (p_partner, p_start, p_end, p_seats, nullif(btrim(p_note), ''), (select auth.uid()))
  returning id into v_id;
  return v_id;
end;
$$;

create function private.unblock_time(p_block uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_partner uuid;
begin
  select partner_id into v_partner from public.appointment_blocks where id = p_block;
  if v_partner is null then
    raise exception 'unknown block' using errcode = 'P0001';
  end if;
  perform private.require_perm(v_partner, 'update_orders');
  delete from public.appointment_blocks where id = p_block;
end;
$$;

-- ---------------------------------------------------------------- offers
create table public.shop_offers (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  title text not null check (length(btrim(title)) between 2 and 60),   -- the salon's own words
  kind text not null check (kind in ('percent', 'flat')),
  percent smallint check (percent between 1 and 90),
  flat_paise bigint check (flat_paise > 0),
  min_bill_paise bigint not null default 0 check (min_bill_paise >= 0),
  max_discount_paise bigint check (max_discount_paise > 0),
  weekdays smallint[] not null default '{1,2,3,4,5,6,7}'
    check (cardinality(weekdays) between 1 and 7 and weekdays <@ array[1,2,3,4,5,6,7]::smallint[]),
  from_time time,                                       -- off-peak: slot start from / before (IST)
  to_time time,
  valid_from date,
  valid_until date,
  first_visit_only boolean not null default false,      -- first booking at this salon
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((kind = 'percent') = (percent is not null) and (kind = 'flat') = (flat_paise is not null)),
  check ((from_time is null) = (to_time is null) and (from_time is null or from_time < to_time)),
  check (valid_until is null or valid_from is null or valid_from <= valid_until)
);
comment on table public.shop_offers is 'A salon''s own offers, applied at booking. One offer or coupon per booking.';
create index shop_offers_partner_idx on public.shop_offers (partner_id, active);
create trigger shop_offers_touch before update on public.shop_offers
for each row execute function private.touch_updated_at();
alter table public.shop_offers enable row level security;
create policy "Anon reads active offers of live shops" on public.shop_offers for select to anon
  using (active and (select private.is_live_shop(partner_id)));
create policy "Offers: live and active, own shop, or admin" on public.shop_offers for select to authenticated
  using ((active and (select private.is_live_shop(partner_id)))
         or (select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Price editors add offers" on public.shop_offers for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_prices')));
create policy "Price editors change offers" on public.shop_offers for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_prices')))
  with check ((select private.has_shop_permission(partner_id, 'edit_prices')));
revoke all on table public.shop_offers from anon, authenticated;
grant select on table public.shop_offers to anon, authenticated;
grant insert (partner_id, title, kind, percent, flat_paise, min_bill_paise, max_discount_paise, weekdays,
              from_time, to_time, valid_from, valid_until, first_visit_only, active),
      update (title, kind, percent, flat_paise, min_bill_paise, max_discount_paise, weekdays,
              from_time, to_time, valid_from, valid_until, first_visit_only, active)
  on table public.shop_offers to authenticated;   -- switch off, never delete (orders point at offers)

create table public.coupons (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9]{3,20}$'),
  title text not null check (length(btrim(title)) between 2 and 60),
  kind text not null check (kind in ('percent', 'flat')),
  percent smallint check (percent between 1 and 90),
  flat_paise bigint check (flat_paise > 0),
  min_bill_paise bigint not null default 0 check (min_bill_paise >= 0),
  max_discount_paise bigint check (max_discount_paise > 0),
  valid_from date,
  valid_until date,
  first_booking_only boolean not null default false,    -- the customer's first booking on Dwaartak
  per_customer_limit smallint not null default 1 check (per_customer_limit between 1 and 100),
  total_limit integer check (total_limit > 0),
  active boolean not null default true,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((kind = 'percent') = (percent is not null) and (kind = 'flat') = (flat_paise is not null)),
  check (valid_until is null or valid_from is null or valid_from <= valid_until)
);
comment on table public.coupons is
  'Dwaartak coupon codes (admin). A salon accepts a coupon in coupon_shops and carries its discount.';
create trigger coupons_touch before update on public.coupons
for each row execute function private.touch_updated_at();

create table public.coupon_shops (
  coupon_id uuid not null references public.coupons (id) on delete cascade,
  partner_id uuid not null references public.partners (id) on delete cascade,
  accepted_by uuid references auth.users (id) on delete set null,
  accepted_at timestamptz not null default now(),
  primary key (coupon_id, partner_id)
);
create index coupon_shops_partner_idx on public.coupon_shops (partner_id);

alter table public.coupons enable row level security;
alter table public.coupon_shops enable row level security;
-- Owners and managers of any shop see the coupons they could accept.
create policy "Admins and shop managers read coupons" on public.coupons for select to authenticated
  using ((select private.is_admin())
         or exists (select 1 from public.partner_members m
                    where m.user_id = (select auth.uid()) and m.status = 'active' and m.role in ('owner', 'manager')));
create policy "Shop members and admins read accepted coupons" on public.coupon_shops for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
revoke all on table public.coupons, public.coupon_shops from anon, authenticated;
grant select on table public.coupons, public.coupon_shops to authenticated;

-- Admin creates or changes a coupon (super admin, audited).
create function private.admin_save_coupon(
  p_id uuid, p_code text, p_title text, p_kind text, p_percent integer, p_flat_paise bigint,
  p_min_bill_paise bigint, p_max_discount_paise bigint, p_valid_from date, p_valid_until date,
  p_first_booking_only boolean, p_per_customer_limit integer, p_total_limit integer, p_active boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid := p_id;
  v_before jsonb;
begin
  perform private.require_super_admin();
  if p_id is null then
    insert into public.coupons (code, title, kind, percent, flat_paise, min_bill_paise, max_discount_paise,
                                valid_from, valid_until, first_booking_only, per_customer_limit, total_limit,
                                active, created_by)
    values (upper(btrim(p_code)), btrim(p_title), p_kind, p_percent, p_flat_paise, coalesce(p_min_bill_paise, 0),
            p_max_discount_paise, p_valid_from, p_valid_until, coalesce(p_first_booking_only, false),
            coalesce(p_per_customer_limit, 1), p_total_limit, coalesce(p_active, true), (select auth.uid()))
    returning id into v_id;
  else
    select to_jsonb(c) into v_before from public.coupons c where id = p_id;
    if v_before is null then
      raise exception 'unknown coupon' using errcode = 'P0001';
    end if;
    -- The code stays once made: customers may already have it.
    update public.coupons set title = btrim(p_title), kind = p_kind, percent = p_percent, flat_paise = p_flat_paise,
      min_bill_paise = coalesce(p_min_bill_paise, 0), max_discount_paise = p_max_discount_paise,
      valid_from = p_valid_from, valid_until = p_valid_until,
      first_booking_only = coalesce(p_first_booking_only, false),
      per_customer_limit = coalesce(p_per_customer_limit, 1), total_limit = p_total_limit,
      active = coalesce(p_active, true)
    where id = p_id;
  end if;
  perform private.audit('admin_save_coupon', 'coupons', v_id::text, v_before,
                        (select to_jsonb(c) from public.coupons c where id = v_id), null);
  return v_id;
end;
$$;

-- The owner accepts a coupon for the salon, or stops accepting it.
create function private.set_coupon_accepted(p_partner uuid, p_coupon uuid, p_accepted boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_perm(p_partner, 'view_money');
  if not exists (select 1 from public.coupons where id = p_coupon) then
    raise exception 'unknown coupon' using errcode = 'P0001';
  end if;
  if p_accepted then
    insert into public.coupon_shops (coupon_id, partner_id, accepted_by)
    values (p_coupon, p_partner, (select auth.uid())) on conflict do nothing;
  else
    delete from public.coupon_shops where coupon_id = p_coupon and partner_id = p_partner;
  end if;
end;
$$;

-- ---------------------------------------------------------------- order columns
alter table public.orders
  add column shop_offer_id uuid references public.shop_offers (id),
  add column coupon_id uuid references public.coupons (id),
  add column offer jsonb check (offer is null or jsonb_typeof(offer) = 'object'),
  add column reminded_at timestamptz,
  add column late_cancel boolean not null default false,
  add constraint orders_one_offer check (shop_offer_id is null or coupon_id is null);
alter table public.order_events drop constraint order_events_kind_check;
alter table public.order_events add constraint order_events_kind_check
  check (kind in ('created', 'status', 'quote', 'date_revised', 'amount', 'token', 'revert', 'rescheduled'));
comment on column public.orders.offer is
  'The offer or coupon applied at booking, frozen: {source, title, code, kind, percent, flat_paise, min_bill_paise, max_discount_paise}.';
comment on column public.orders.late_cancel is 'The customer cancelled inside the free-cancel window (shown to admin; no penalty in v1).';
create index orders_shop_offer_idx on public.orders (shop_offer_id);
create index orders_coupon_idx on public.orders (coupon_id);
create index orders_appointments_idx on public.orders (partner_id, slot_start)
  where flow_type = 'appointment' and status in ('confirmed', 'in_progress');
create index orders_appointments_customer_idx on public.orders (customer_id, slot_start)
  where flow_type = 'appointment' and status in ('confirmed', 'in_progress');

-- What an offer takes off a bill (0 under the minimum bill).
create function private.offer_paise(p_offer jsonb, p_bill bigint)
returns bigint
language sql
immutable
set search_path = ''
as $$
  select case
    when p_offer is null or p_bill is null or p_bill < coalesce((p_offer ->> 'min_bill_paise')::bigint, 0) then 0
    else least(p_bill,
               coalesce((p_offer ->> 'max_discount_paise')::bigint, p_bill),
               case p_offer ->> 'kind'
                 when 'percent' then round(p_bill * (p_offer ->> 'percent')::numeric / 100)::bigint
                 else coalesce((p_offer ->> 'flat_paise')::bigint, 0) end)
  end;
$$;

-- The bill adds the offer line (appointments have no app discount, express
-- or pickup; those stay 0).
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
    'offer_title', o.offer ->> 'title',
    'offer_code', o.offer ->> 'code',
    'offer_paise', b.offer,
    'total_paise', b.items + b.express - b.discount - b.offer + o.pickup_fee_paise)
  from (select x.items, x.express, x.discount,
               private.offer_paise(o.offer, x.items + x.express - x.discount) as offer
        from (select y.items, y.express, round((y.items + y.express) * o.discount_pct / 100.0)::bigint as discount
              from (select coalesce(o.amount_final_paise, o.amount_estimated_paise) as items,
                           round(coalesce(o.amount_final_paise, o.amount_estimated_paise) * o.express_pct / 100.0)::bigint
                             as express) y) x) b;
$$;

-- ---------------------------------------------------------------- transitions
insert into private.order_transitions (flow, from_status, to_status, actor)
select 'appointment'::public.flow_type, fr::public.order_status, t::public.order_status, a
from (values
  ('confirmed', 'in_progress', 'shop'),             -- arrived
  ('confirmed', 'completed', 'internal'),           -- done (shop skipped "arrived")
  ('in_progress', 'completed', 'internal'),         -- done, with the amount paid
  ('in_progress', 'completed', 'system'),           -- the shop forgot to close it
  ('confirmed', 'no_show', 'shop'),
  ('confirmed', 'no_show', 'system'),
  ('no_show', 'completed', 'internal'),             -- the shop corrects a no-show the same day
  ('confirmed', 'cancelled_by_customer', 'customer'),
  ('confirmed', 'cancelled_by_partner', 'shop'),
  ('in_progress', 'cancelled_by_partner', 'shop')
) as v(fr, t, a);

-- Time rules the generic transition can't know.
create function private.appointment_rules()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  cfg public.app_config%rowtype;
begin
  if new.flow_type <> 'appointment' or new.status is not distinct from old.status then
    return new;
  end if;
  select * into cfg from public.app_config where id = 1;
  if new.status = 'cancelled_by_customer' then
    new.late_cancel := now() > old.slot_start - make_interval(mins => cfg.free_cancel_minutes);
    if now() >= old.slot_start then
      raise exception 'the appointment time has passed' using errcode = 'P0001';
    end if;
  elsif new.status = 'no_show' and (select auth.uid()) is not null
        and now() < old.slot_start + make_interval(mins => cfg.no_show_after_minutes) then
    raise exception 'a no-show can be marked % minutes after the start', cfg.no_show_after_minutes using errcode = 'P0001';
  elsif new.status = 'in_progress' and now() < old.slot_start - interval '60 minutes' then
    raise exception 'too early to mark the customer arrived' using errcode = 'P0001';
  elsif new.status = 'completed' and old.status = 'confirmed' and now() < old.slot_start - interval '60 minutes' then
    raise exception 'too early to mark it done' using errcode = 'P0001';
  elsif new.status = 'completed' and old.status = 'no_show' and now() > old.slot_end + interval '24 hours' then
    raise exception 'a no-show can only be corrected within a day' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke execute on function private.appointment_rules() from public, anon, authenticated;
create trigger orders_appointment_rules before update of status on public.orders
for each row execute function private.appointment_rules();

-- ---------------------------------------------------------------- slots
-- Most seats taken at any moment in [p_from, p_to): bookings take one seat,
-- blocked time its seats (null = all). p_skip leaves one booking out
-- (rescheduling it).
create function private.peak_busy(p_partner uuid, p_from timestamptz, p_to timestamptz, p_skip uuid default null)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  with busy as (
    select o.slot_start as s, o.slot_end as e, 1 as n
    from public.orders o
    where o.partner_id = p_partner and o.flow_type = 'appointment' and o.status in ('confirmed', 'in_progress')
      and o.slot_start < p_to and o.slot_end > p_from and o.id is distinct from p_skip
    union all
    select b.starts_at, b.ends_at, coalesce(b.seats, 1000)
    from public.appointment_blocks b
    where b.partner_id = p_partner and b.starts_at < p_to and b.ends_at > p_from
  ),
  points as (
    select p_from as pt union select s from busy where s > p_from
  )
  select coalesce(max((select sum(n) from busy where s <= pt and e > pt)), 0)::integer from points;
$$;

-- Every start time on a day for p_minutes of services: from opening, every
-- slot_step_min, while the services fit before closing; with the seats left
-- (0 = full). Past times, holidays and days beyond the booking window give
-- nothing. A shop with no hours set has no slots.
create function private.free_slots(p_partner uuid, p_day date, p_minutes integer, p_skip uuid default null)
returns table (slot_start timestamptz, seats_left integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  p public.partners%rowtype;
  cfg public.app_config%rowtype;
begin
  select * into p from public.partners where id = p_partner;
  if p.id is null or p_minutes is null or p_minutes not between 5 and 720 then
    return;
  end if;
  if p.status <> 'live' and not private.has_shop_permission(p_partner, 'view_shop') then
    return;
  end if;
  select * into cfg from public.app_config where id = 1;
  if p_day is null or p_day < private.today_ist() or p_day >= private.today_ist() + cfg.booking_days_ahead
     or exists (select 1 from public.partner_holidays h where h.partner_id = p_partner and p_day between h.from_date and h.to_date) then
    return;
  end if;
  return query
  select x.st, greatest(p.seats - private.peak_busy(p_partner, x.st, x.st + make_interval(mins => p_minutes), p_skip), 0)
  from (
    select ((p_day + h.opens) at time zone 'Asia/Kolkata') + make_interval(mins => g * p.slot_step_min) as st,
           ((p_day + h.closes) at time zone 'Asia/Kolkata') as closes_at
    from public.partner_hours h
    cross join lateral generate_series(0, (extract(epoch from h.closes - h.opens) / 60 / p.slot_step_min)::int) g
    where h.partner_id = p_partner and h.weekday = extract(isodow from p_day)
  ) x
  where x.st + make_interval(mins => p_minutes) <= x.closes_at and x.st > now()
  order by x.st;
end;
$$;

-- ---------------------------------------------------------------- offers at booking
-- Whether an offer or coupon applies, and what it takes off. p_bill is the
-- services' total; p_start the slot.
create function private.offer_check(
  p_customer uuid, p_partner uuid, p_bill bigint, p_start timestamptz,
  p_offer public.shop_offers, p_coupon public.coupons
)
returns text   -- null = applies, else why not
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_local timestamp := p_start at time zone 'Asia/Kolkata';
  v_used integer;
begin
  if p_offer.id is not null then
    if not p_offer.active or p_offer.partner_id <> p_partner then return 'not_available'; end if;
    if (p_offer.valid_from is not null and v_local::date < p_offer.valid_from)
       or (p_offer.valid_until is not null and v_local::date > p_offer.valid_until) then return 'not_on_this_date'; end if;
    if not (extract(isodow from v_local)::smallint = any (p_offer.weekdays)) then return 'not_on_this_day'; end if;
    if p_offer.from_time is not null and not (v_local::time >= p_offer.from_time and v_local::time < p_offer.to_time) then
      return 'not_at_this_time';
    end if;
    if p_offer.first_visit_only and p_customer is not null and exists (
        select 1 from public.orders o where o.customer_id = p_customer and o.partner_id = p_partner
          and o.status in ('confirmed', 'in_progress', 'completed')) then
      return 'first_visit_only';
    end if;
    if p_bill < p_offer.min_bill_paise then return 'below_min_bill'; end if;
    return null;
  end if;
  if p_coupon.id is not null then
    if not p_coupon.active then return 'not_available'; end if;
    if not exists (select 1 from public.coupon_shops cs where cs.coupon_id = p_coupon.id and cs.partner_id = p_partner) then
      return 'not_at_this_salon';
    end if;
    if (p_coupon.valid_from is not null and v_local::date < p_coupon.valid_from)
       or (p_coupon.valid_until is not null and private.today_ist() > p_coupon.valid_until) then return 'expired'; end if;
    if p_customer is not null then
      select count(*) into v_used from public.orders o
      where o.customer_id = p_customer and o.coupon_id = p_coupon.id
        and o.status in ('confirmed', 'in_progress', 'completed');
      if v_used >= p_coupon.per_customer_limit then return 'already_used'; end if;
      if p_coupon.first_booking_only and exists (
          select 1 from public.orders o where o.customer_id = p_customer
            and o.status not in ('cancelled_by_customer', 'cancelled_by_partner', 'declined', 'expired')) then
        return 'first_booking_only';
      end if;
    end if;
    if p_coupon.total_limit is not null and (
        select count(*) from public.orders o where o.coupon_id = p_coupon.id
          and o.status in ('confirmed', 'in_progress', 'completed')) >= p_coupon.total_limit then
      return 'used_up';
    end if;
    if p_bill < p_coupon.min_bill_paise then return 'below_min_bill'; end if;
    return null;
  end if;
  return 'not_available';
end;
$$;

create function private.offer_terms(p_offer public.shop_offers, p_coupon public.coupons)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case
    when p_offer.id is not null then jsonb_build_object('source', 'shop', 'title', p_offer.title, 'kind', p_offer.kind,
      'percent', p_offer.percent, 'flat_paise', p_offer.flat_paise, 'min_bill_paise', p_offer.min_bill_paise,
      'max_discount_paise', p_offer.max_discount_paise)
    when p_coupon.id is not null then jsonb_build_object('source', 'coupon', 'title', p_coupon.title, 'code', p_coupon.code,
      'kind', p_coupon.kind, 'percent', p_coupon.percent, 'flat_paise', p_coupon.flat_paise,
      'min_bill_paise', p_coupon.min_bill_paise, 'max_discount_paise', p_coupon.max_discount_paise)
  end;
$$;

-- The offers page: the salon's offers and the coupons it accepts for these
-- services at this time, each with what it takes off or why it doesn't
-- apply; the best one is marked. A typed code (p_code) is checked too.
create function private.booking_offers(p_partner uuid, p_service_ids uuid[], p_start timestamptz, p_code text default null)
returns table (source text, id uuid, code text, title text, discount_paise bigint, reason text, best boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_bill bigint;
  v_none public.coupons;
  v_no_offer public.shop_offers;
begin
  select coalesce(sum(s.price_paise), 0) into v_bill
  from public.services s
  where s.id = any (p_service_ids) and s.partner_id = p_partner and s.active and s.flow_type = 'appointment';
  return query
  with c as (
    select 'shop'::text as source, o.id, null::text as code, o.title,
           private.offer_check(v_user, p_partner, v_bill, p_start, o, v_none) as reason,
           private.offer_paise(private.offer_terms(o, v_none), v_bill) as discount
    from public.shop_offers o
    where o.partner_id = p_partner and o.active and private.is_live_shop(p_partner)
    union all
    select 'coupon', k.id, k.code, k.title,
           private.offer_check(v_user, p_partner, v_bill, p_start, v_no_offer, k),
           private.offer_paise(private.offer_terms(v_no_offer, k), v_bill)
    from public.coupons k
    where k.active and private.is_live_shop(p_partner)
      and (exists (select 1 from public.coupon_shops cs where cs.coupon_id = k.id and cs.partner_id = p_partner)
           or k.code = upper(btrim(p_code)))
  ),
  ranked as (
    select c.*, row_number() over (order by case when c.reason is null then 0 else 1 end, c.discount desc, c.title) as rn
    from c
  )
  select r.source, r.id, r.code, r.title, case when r.reason is null then r.discount else 0 end, r.reason,
         r.rn = 1 and r.reason is null and r.discount > 0
  from ranked r
  order by r.rn;
end;
$$;

-- ---------------------------------------------------------------- booking
-- Confirmed at once. p_offer (a salon offer) or p_coupon (a code), not both.
create function private.book_appointment(
  p_partner uuid, p_service_ids uuid[], p_start timestamptz,
  p_offer uuid default null, p_coupon text default null, p_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_name text;
  p public.partners%rowtype;
  cfg public.app_config%rowtype;
  v_minutes integer;
  v_bill bigint;
  v_category smallint;
  v_n integer;
  v_end timestamptz;
  v_local timestamp;
  o public.shop_offers;
  k public.coupons;
  v_why text;
  v_id uuid;
begin
  select display_name into v_name from public.profiles where id = v_user and phone is not null;
  if not found then
    raise exception 'verify your mobile number first' using errcode = 'P0001';
  end if;
  select * into cfg from public.app_config where id = 1;
  -- The lock: bookings at one salon go one at a time from here.
  select * into p from public.partners where id = p_partner and status = 'live' for update;
  if p.id is null then
    raise exception 'this salon is not available' using errcode = 'P0001';
  end if;
  if not p.accepting_requests then
    raise exception 'this salon is not taking bookings right now' using errcode = 'P0001';
  end if;
  if p_service_ids is null or cardinality(p_service_ids) not between 1 and 10
     or cardinality(p_service_ids) <> (select count(distinct x) from unnest(p_service_ids) x) then
    raise exception 'choose 1 to 10 different services' using errcode = 'P0001';
  end if;
  select count(*), sum(s.duration_min), sum(s.price_paise), min(s.category_id)
    into v_n, v_minutes, v_bill, v_category
  from public.services s
  where s.id = any (p_service_ids) and s.partner_id = p_partner and s.active and s.flow_type = 'appointment';
  if v_n <> cardinality(p_service_ids) then
    raise exception 'a service is not available' using errcode = 'P0001';
  end if;
  if p_start is null or p_start <= now() then
    raise exception 'that time has passed' using errcode = 'P0001';
  end if;
  v_end := p_start + make_interval(mins => v_minutes);
  v_local := p_start at time zone 'Asia/Kolkata';
  if not exists (select 1 from private.free_slots(p_partner, v_local::date, v_minutes) f
                 where f.slot_start = p_start and f.seats_left > 0) then
    if exists (select 1 from private.free_slots(p_partner, v_local::date, v_minutes) f where f.slot_start = p_start) then
      raise exception 'this time was just booked, choose another' using errcode = 'P0001';
    end if;
    raise exception 'this time is not available' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.orders x
             where x.customer_id = v_user and x.flow_type = 'appointment' and x.status in ('confirmed', 'in_progress')
               and x.slot_start < v_end and x.slot_end > p_start) then
    raise exception 'you already have an appointment at this time' using errcode = 'P0001';
  end if;
  if (select count(*) from public.orders x
      where x.customer_id = v_user and x.flow_type = 'appointment' and x.status = 'confirmed') >= 5 then
    raise exception 'you can have up to 5 upcoming appointments' using errcode = 'P0001';
  end if;

  if p_offer is not null and p_coupon is not null then
    raise exception 'use one offer or one coupon' using errcode = 'P0001';
  end if;
  if p_offer is not null then
    select * into o from public.shop_offers where id = p_offer;
    v_why := private.offer_check(v_user, p_partner, v_bill, p_start, o, null);
  elsif nullif(btrim(p_coupon), '') is not null then
    select * into k from public.coupons where code = upper(btrim(p_coupon));
    v_why := private.offer_check(v_user, p_partner, v_bill, p_start, null, k);
  end if;
  if v_why is not null then
    raise exception 'this offer can''t be used: %', v_why using errcode = 'P0001';
  end if;

  insert into public.orders (code, city_id, customer_id, customer_name, partner_id, flow_type, category_id, status,
                             mode, slot_start, slot_end, amount_estimated_paise, commission_rate_bps, notes,
                             discount_pct, shop_offer_id, coupon_id, offer)
  values (private.next_order_code(p.city_id), p.city_id, v_user, coalesce(nullif(btrim(v_name), ''), 'Customer'),
          p_partner, 'appointment', v_category, 'confirmed', 'shop_visit', p_start, v_end, v_bill, 0,
          nullif(btrim(p_notes), ''), 0, o.id, k.id, private.offer_terms(o, k))
  returning id into v_id;
  insert into public.order_items (order_id, service_id, service_version, label, pricing_mode, qty, unit_price_paise)
  select v_id, s.id, s.version, s.custom_name, s.pricing_mode, 1, s.price_paise
  from public.services s where s.id = any (p_service_ids);
  insert into public.order_events (order_id, kind, to_status, actor_id, actor_role)
  values (v_id, 'created', 'confirmed', v_user, 'customer');
  return v_id;
end;
$$;

-- The customer (until the free-cancel time) or the shop moves a booking to
-- another free time. The offer stays if it still applies, else it is
-- dropped. Returns whether the offer was kept.
create function private.reschedule_appointment(p_order uuid, p_start timestamptz)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  cfg public.app_config%rowtype;
  v_actor text;
  v_minutes integer;
  v_end timestamptz;
  so public.shop_offers;
  k public.coupons;
  v_kept boolean := true;
begin
  select * into o from public.orders where id = p_order;
  if o.id is null or o.flow_type <> 'appointment' then
    raise exception 'unknown appointment' using errcode = 'P0001';
  end if;
  perform 1 from public.partners where id = o.partner_id for update;   -- same lock as booking
  select * into o from public.orders where id = p_order for update;
  v_actor := private.order_actor(o);
  if coalesce(v_actor, '') not in ('customer', 'shop') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if o.status <> 'confirmed' then
    raise exception 'only upcoming appointments can be moved' using errcode = 'P0001';
  end if;
  select * into cfg from public.app_config where id = 1;
  if v_actor = 'customer' and now() > o.slot_start - make_interval(mins => cfg.free_cancel_minutes) then
    raise exception 'it''s too close to the time to move it; chat with the salon' using errcode = 'P0001';
  end if;
  v_minutes := (extract(epoch from o.slot_end - o.slot_start) / 60)::int;
  v_end := p_start + make_interval(mins => v_minutes);
  if p_start is null or p_start = o.slot_start or not exists (
      select 1 from private.free_slots(o.partner_id, (p_start at time zone 'Asia/Kolkata')::date, v_minutes, o.id) f
      where f.slot_start = p_start and f.seats_left > 0) then
    raise exception 'this time is not available' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.orders x
             where x.customer_id = o.customer_id and x.id <> o.id and x.flow_type = 'appointment'
               and x.status in ('confirmed', 'in_progress') and x.slot_start < v_end and x.slot_end > p_start) then
    raise exception 'the customer already has an appointment at this time' using errcode = 'P0001';
  end if;
  if o.shop_offer_id is not null then
    select * into so from public.shop_offers where id = o.shop_offer_id;
    v_kept := private.offer_check(o.customer_id, o.partner_id, o.amount_estimated_paise, p_start, so, null) is null;
  end if;
  -- A coupon was checked at booking and counts as used; the time doesn't change it.
  update public.orders set slot_start = p_start, slot_end = v_end, reminded_at = null,
    shop_offer_id = case when v_kept then shop_offer_id end,
    offer = case when v_kept then offer end
  where id = p_order;
  insert into public.order_events (order_id, kind, from_status, to_status, actor_id, actor_role, employee_code, note)
  values (p_order, 'rescheduled', o.status, o.status, (select auth.uid()), v_actor,
          case when v_actor = 'shop' then private.my_employee_code(o.partner_id) end,
          to_char(o.slot_start at time zone 'Asia/Kolkata', 'YYYY-MM-DD HH24:MI') || ' -> '
            || to_char(p_start at time zone 'Asia/Kolkata', 'YYYY-MM-DD HH24:MI'));
  if v_actor = 'customer' then
    perform private.notify_shop(o.partner_id, 'booking_rescheduled', jsonb_build_object('order_code', o.code),
                                o.id, null, 'booking_rescheduled:' || o.id || ':' || p_start, true);
  else
    perform private.notify(o.customer_id, 'customer', 'booking_rescheduled_by_shop',
      jsonb_build_object('order_code', o.code, 'shop_name', (select shop_name from public.partners where id = o.partner_id)),
      o.id, null, o.partner_id, 'booking_rescheduled_by_shop:' || o.id || ':' || p_start, true);
  end if;
  return v_kept;
end;
$$;

-- The shop closes a visit: what the services came to (null = as booked;
-- "from" prices may be higher), the amount paid and how.
create function private.complete_appointment(p_order uuid, p_items_paise bigint, p_amount_paid_paise bigint, p_payment_mode text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
begin
  select * into o from public.orders where id = p_order for update;
  if o.id is null or o.flow_type <> 'appointment' then
    raise exception 'unknown appointment' using errcode = 'P0001';
  end if;
  perform private.require_perm(o.partner_id, 'update_orders');
  perform private.check_move(o, 'completed', 'internal');
  if p_items_paise is not null and p_items_paise < 0 then
    raise exception 'the amount can''t be negative' using errcode = 'P0001';
  end if;
  if p_amount_paid_paise is null or p_amount_paid_paise < 0 then
    raise exception 'enter the amount paid' using errcode = 'P0001';
  end if;
  update public.orders set amount_final_paise = coalesce(p_items_paise, amount_estimated_paise),
    amount_paid_paise = p_amount_paid_paise, payment_mode = p_payment_mode, paid_at = now()
  where id = p_order;
  perform private.apply_transition(p_order, 'completed', 'internal', null);
end;
$$;

-- ---------------------------------------------------------------- notifications
-- Adds bookings to the order events: a new booking goes to the shop; a
-- cancel or no-show to the other side. Codes and names only.
create or replace function private.notify_order_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_shop text;
  v_params jsonb;
  v_kind text;
  v_by_customer boolean := (select auth.uid()) is not distinct from new.customer_id;
  v_appt boolean := new.flow_type = 'appointment';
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
    elsif v_appt and new.status = 'confirmed' then
      perform private.notify_shop(new.partner_id, 'new_booking', jsonb_build_object('order_code', new.code),
                                  new.id, null, 'booking:' || new.id, true);
    end if;
    return null;
  end if;
  if new.status is not distinct from old.status then
    return null;
  end if;

  -- To the customer (not about their own action).
  v_kind := case
    when v_by_customer then null
    when v_appt and new.status = 'cancelled_by_partner' then 'booking_cancelled_by_shop'
    when v_appt and new.status = 'no_show' then 'booking_no_show'
    when v_appt then null
    when new.status = 'accepted' then 'request_accepted'
    when new.status = 'declined' then 'request_declined'
    when new.status = 'expired' then 'request_expired'
    when new.status = 'cancelled_by_partner' then 'order_cancelled_by_shop'
    when new.status = 'received' then 'items_received'
    when new.status = 'ready' then 'order_ready'
  end;
  if v_kind is not null then
    perform private.notify(new.customer_id, 'customer', v_kind, v_params, new.id, null, new.partner_id,
                           v_kind || ':' || new.id, v_appt);
  end if;

  -- To the shop.
  v_kind := case
    when v_appt and new.status = 'cancelled_by_customer' then 'booking_cancelled'
    when v_appt then null
    when new.status = 'cancelled_by_customer' then 'request_cancelled'
    when new.status = 'expired' then 'request_missed'
    when new.status = 'received' and v_by_customer then 'amount_approved'
  end;
  if v_kind is not null then
    perform private.notify_shop(new.partner_id, v_kind, jsonb_build_object('order_code', new.code),
                                new.id, null, v_kind || ':' || new.id, v_appt);
  end if;
  return null;
end;
$$;

-- ---------------------------------------------------------------- timers
-- Section 2's timers plus appointments: a reminder 2 h before; a no-show
-- 1 h after the slot if nobody marked the visit; completed 6 h after the
-- slot if the shop marked the arrival but not the end.
create or replace function private.run_timers()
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
  n_reminded int := 0; n_appt_no_show int := 0; n_appt_done int := 0;
begin
  select * into cfg from public.app_config where id = 1;

  for r in select id from public.orders where status = 'requested' and respond_by < now() loop
    if private.system_move(r.id, 'expired', 'no reply in time') then n_requests := n_requests + 1; end if;
  end loop;
  for r in select id from public.orders where status = 'hold_requested' and respond_by < now() loop
    if private.system_move(r.id, 'reservation_expired', 'shop did not confirm the hold in time') then n_holds := n_holds + 1; end if;
  end loop;
  update public.quotes set status = 'expired' where status = 'sent' and valid_until < now();
  for r in select o.id from public.orders o
           where o.status = 'quoted'
             and not exists (select 1 from public.quotes q where q.order_id = o.id and q.status = 'sent') loop
    if private.system_move(r.id, 'quote_expired', 'quote not answered in time') then n_quotes := n_quotes + 1; end if;
  end loop;
  for r in select id from public.orders where status = 'awaiting_token' and hold_expires_at < now() loop
    if private.system_move(r.id, 'reservation_expired', 'token not received in time') then n_tokens := n_tokens + 1; end if;
  end loop;
  for r in select id from public.orders where status = 'reserved' and hold_expires_at < now() loop
    if private.system_move(r.id, 'reservation_expired', 'not collected in the chosen slot') then n_reserved := n_reserved + 1; end if;
  end loop;
  for r in select id from public.orders
           where (status = 'delivered' and delivered_at < now() - make_interval(hours => cfg.auto_complete_hours))
              or status = 'collected' loop
    if private.system_move(r.id, 'completed', null) then n_completed := n_completed + 1; end if;
  end loop;
  for r in select id from public.orders
           where flow_type = 'quick_job' and status = 'accepted' and slot_end < now() - interval '24 hours'
             and final_approval_requested_at is null loop
    if private.system_move(r.id, 'no_show', 'not dropped off within a day of the slot') then n_no_show := n_no_show + 1; end if;
  end loop;

  -- Appointments.
  for r in select o.id, o.code, o.customer_id, o.partner_id, p.shop_name
           from public.orders o join public.partners p on p.id = o.partner_id
           where o.flow_type = 'appointment' and o.status = 'confirmed' and o.reminded_at is null
             and o.slot_start > now() and o.slot_start <= now() + interval '2 hours'
             and o.created_at < now() - interval '15 minutes' loop
    update public.orders set reminded_at = now() where id = r.id;
    perform private.notify(r.customer_id, 'customer', 'booking_reminder',
                           jsonb_build_object('order_code', r.code, 'shop_name', r.shop_name),
                           r.id, null, r.partner_id, 'booking_reminder:' || r.id, true);
    n_reminded := n_reminded + 1;
  end loop;
  for r in select id from public.orders
           where flow_type = 'appointment' and status = 'confirmed' and slot_end < now() - interval '1 hour' loop
    if private.system_move(r.id, 'no_show', 'the visit was not marked') then n_appt_no_show := n_appt_no_show + 1; end if;
  end loop;
  for r in select id from public.orders
           where flow_type = 'appointment' and status = 'in_progress' and slot_end < now() - interval '6 hours' loop
    if private.system_move(r.id, 'completed', 'closed automatically') then n_appt_done := n_appt_done + 1; end if;
  end loop;

  n_deleted := private.process_account_deletions();

  return jsonb_build_object('requests_expired', n_requests, 'holds_expired', n_holds, 'quotes_expired', n_quotes,
    'tokens_expired', n_tokens, 'reservations_expired', n_reserved, 'completed', n_completed,
    'no_show', n_no_show, 'accounts_deleted', n_deleted, 'reminders', n_reminded,
    'appointments_no_show', n_appt_no_show, 'appointments_completed', n_appt_done);
end;
$$;

-- ---------------------------------------------------------------- grants
revoke execute on function private.peak_busy(uuid, timestamptz, timestamptz, uuid),
  private.offer_check(uuid, uuid, bigint, timestamptz, public.shop_offers, public.coupons),
  private.offer_terms(public.shop_offers, public.coupons), private.offer_paise(jsonb, bigint)
  from public, anon, authenticated;

-- API wrappers (the pattern of 20261204084437_rpc_wrappers.sql).
do $$
declare
  f record;
  v_anon boolean;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname as name,
           pg_get_function_arguments(p.oid) as args, pg_get_function_result(p.oid) as result,
           pg_get_function_identity_arguments(p.oid) as ident
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname in (
      'set_booking_settings', 'block_time', 'unblock_time', 'admin_save_coupon', 'set_coupon_accepted',
      'free_slots', 'booking_offers', 'book_appointment', 'reschedule_appointment', 'complete_appointment')
  loop
    v_anon := f.name in ('free_slots', 'booking_offers');   -- browse before signing in
    execute format('revoke execute on function %s from public', f.sig);
    execute format('grant execute on function %s to authenticated%s', f.sig, case when v_anon then ', anon' else '' end);
    if not v_anon then
      execute format('revoke execute on function %s from anon', f.sig);
    end if;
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
    execute format('revoke execute on function public.%I(%s) from public', f.name, f.ident);
    execute format('grant execute on function public.%I(%s) to authenticated%s', f.name, f.ident,
                   case when v_anon then ', anon' else '' end);
    if not v_anon then
      execute format('revoke execute on function public.%I(%s) from anon', f.name, f.ident);
    end if;
  end loop;
end;
$$;
