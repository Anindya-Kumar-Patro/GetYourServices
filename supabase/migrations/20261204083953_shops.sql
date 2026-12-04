-- Shops and the people in them (Section 2, step 3).
--   service_categories (admin-managed), partners + partner_private,
--   partner_categories, partner_hours, partner_holidays, partner_members
--   (owner / manager / staff / runner + toggles + EMP codes), partner_invites,
--   partner_documents, commission_rates, partner_agreements,
--   private.has_shop_permission(), and the RPCs that carry the rules.
-- Roles table: docs/DECISIONS.md ("Roles and permissions").

create extension if not exists btree_gist with schema extensions;

-- Fix: without MFA admin_role() is null, so `= 'super_admin'` was null, and
-- `if not null` does not raise in plpgsql. Policies were safe (null = deny);
-- functions using `if not private.is_super_admin()` were not. Always boolean.
create or replace function private.is_super_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
begin atomic
  select coalesce(private.admin_role() = 'super_admin'::public.admin_role, false);
end;

-- ---------------------------------------------------------------- enums
create type public.flow_type as enum ('custom_order', 'quick_job', 'catalogue');
create type public.partner_status as enum ('draft', 'submitted', 'under_review', 'live', 'rejected', 'suspended', 'closed');
create type public.member_role as enum ('owner', 'manager', 'staff', 'runner');
create type public.member_status as enum ('active', 'paused', 'removed');
create type public.hold_policy as enum ('no_payment', 'token_required');
create type public.doc_kind as enum ('id_proof', 'shop_proof', 'gst', 'other');
create type public.doc_status as enum ('pending', 'approved', 'rejected');

-- ---------------------------------------------------------------- categories
-- What a shop can offer. Admin-managed so a new service type (shoe repair,
-- home cleaning...) needs no app update.
create table public.service_categories (
  id smallint generated always as identity primary key,
  slug text not null unique check (slug ~ '^[a-z0-9]+(_[a-z0-9]+)*$'),
  vertical text not null default 'clothing' check (vertical ~ '^[a-z_]+$'),
  name jsonb not null check (private.is_i18n(name)),
  flow_types public.flow_type[] not null check (cardinality(flow_types) > 0),
  icon text not null check (icon ~ '^[a-z_]+$'),  -- AppIcons key
  sort smallint not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger service_categories_touch before update on public.service_categories
for each row execute function private.touch_updated_at();

alter table public.service_categories enable row level security;
create policy "Anyone reads service categories" on public.service_categories for select to anon, authenticated using (true);
create policy "Super admins add service categories" on public.service_categories for insert to authenticated
  with check ((select private.is_super_admin()));
create policy "Super admins edit service categories" on public.service_categories for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));
revoke all on table public.service_categories from anon, authenticated;
grant select on table public.service_categories to anon, authenticated;
grant insert, update on table public.service_categories to authenticated;

-- TODO(l10n-review): Odia/Hindi names are machine drafts.
insert into public.service_categories (slug, name, flow_types, icon, sort) values
  ('tailoring',  '{"en": "Tailoring", "or": "ସିଲେଇ", "hi": "सिलाई"}', '{custom_order}', 'tailoring', 1),
  ('alteration', '{"en": "Alterations", "or": "ମରାମତି", "hi": "ऑल्टरेशन"}', '{quick_job,custom_order}', 'alteration', 2),
  ('laundry',    '{"en": "Laundry", "or": "ଲଣ୍ଡ୍ରି", "hi": "लॉन्ड्री"}', '{quick_job}', 'laundry', 3),
  ('dry_clean',  '{"en": "Dry cleaning", "or": "ଡ୍ରାଇ କ୍ଲିନିଂ", "hi": "ड्राई क्लीनिंग"}', '{quick_job}', 'dry_clean', 4),
  ('embroidery', '{"en": "Embroidery", "or": "ଏମ୍ବ୍ରଏଡେରୀ", "hi": "कढ़ाई"}', '{custom_order}', 'embroidery', 5),
  ('fabric',     '{"en": "Fabric & handloom", "or": "କପଡ଼ା ଓ ହସ୍ତତନ୍ତ", "hi": "कपड़ा और हथकरघा"}', '{catalogue}', 'fabric', 6);

-- ---------------------------------------------------------------- partners
-- areas get (id, city_id) unique so a shop's area must be in the shop's city.
alter table public.areas add constraint areas_id_city_key unique (id, city_id);

create table public.partners (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  shop_name text not null check (length(btrim(shop_name)) between 2 and 80),
  description text check (length(description) <= 1000),
  city_id smallint not null references public.cities (id),
  area_id integer not null,
  address text not null check (length(btrim(address)) between 5 and 300),
  landmark text check (length(landmark) <= 120),
  lat numeric(9, 6) check (lat between -90 and 90),
  lng numeric(9, 6) check (lng between -180 and 180),
  phone_public text check (phone_public ~ '^\+[1-9][0-9]{7,14}$'),  -- the shop's own number, public
  languages text[] not null default '{}' check (languages <@ array['en','or','hi','bn','te','ta','kn','ml','mr','gu','pa','ur','as']::text[]),
  serves text[] not null default '{}' check (serves <@ array['women','men','kids']::text[]),
  home_measurement_enabled boolean not null default false,
  home_measurement_radius_km smallint check (home_measurement_radius_km between 1 and 50),
  home_measurement_fee_paise bigint check (home_measurement_fee_paise >= 0),
  pickup_enabled boolean not null default false,
  pickup_radius_km smallint check (pickup_radius_km between 1 and 50),
  pickup_fee_paise bigint check (pickup_fee_paise >= 0),
  express_enabled boolean not null default false,
  express_surcharge_pct smallint check (express_surcharge_pct between 0 and 200),
  accepting_requests boolean not null default true,      -- "paused" in the app
  hold_policy public.hold_policy not null default 'no_payment',
  token_paise bigint check (token_paise > 0),
  women_tailors_declared boolean not null default false,
  women_tailors_verified_at timestamptz,                  -- set by admin: "Verified" badge
  status public.partner_status not null default 'draft',
  status_reason text,
  submitted_at timestamptz,
  verified_at timestamptz,                                -- first time live
  review_requested_at timestamptz,                        -- name/address changed while live
  reply_rate_pct smallint check (reply_rate_pct between 0 and 100),
  reply_p50_minutes integer check (reply_p50_minutes >= 0),
  on_time_pct smallint check (on_time_pct between 0 and 100),
  rating_avg numeric(2, 1) check (rating_avg between 1 and 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  metrics_updated_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (area_id, city_id) references public.areas (id, city_id),
  check (hold_policy <> 'token_required' or token_paise is not null),
  check (not home_measurement_enabled or home_measurement_radius_km is not null),
  check (not pickup_enabled or pickup_radius_km is not null),
  check (not express_enabled or express_surcharge_pct is not null)
);
comment on table public.partners is 'A shop. Public profile fields only; payment/legal details are in partner_private.';
create index partners_city_status_idx on public.partners (city_id, status);
create index partners_area_status_idx on public.partners (area_id, status);
create index partners_name_trgm_idx on public.partners using gin (shop_name extensions.gin_trgm_ops);

-- Owner-only details: never readable by customers or staff.
create table public.partner_private (
  partner_id uuid primary key references public.partners (id) on delete cascade,
  upi_id text check (upi_id ~ '^[a-zA-Z0-9._-]{2,200}@[a-zA-Z]{2,64}$'),
  gst_number text check (gst_number ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$'),
  udyam_number text check (udyam_number ~ '^UDYAM-[A-Z]{2}-[0-9]{2}-[0-9]{7}$'),
  updated_at timestamptz not null default now()
);

create table public.partner_categories (
  partner_id uuid not null references public.partners (id) on delete cascade,
  category_id smallint not null references public.service_categories (id),
  primary key (partner_id, category_id)
);
create index partner_categories_category_idx on public.partner_categories (category_id);

-- Opening hours in the city's local time (IST). ISO weekday 1 = Monday.
-- Several rows a day allowed (lunch break); they may not overlap.
create table public.partner_hours (
  id bigint generated always as identity primary key,
  partner_id uuid not null references public.partners (id) on delete cascade,
  weekday smallint not null check (weekday between 1 and 7),
  opens time not null,
  closes time not null,
  check (opens < closes),
  exclude using gist (
    partner_id with =,
    weekday with =,
    int4range((extract(epoch from opens) / 60)::int, (extract(epoch from closes) / 60)::int) with &&
  )
);
create index partner_hours_partner_idx on public.partner_hours (partner_id, weekday);

create table public.partner_holidays (
  id bigint generated always as identity primary key,
  partner_id uuid not null references public.partners (id) on delete cascade,
  from_date date not null,
  to_date date not null,
  note text check (length(note) <= 120),
  check (from_date <= to_date)
);
create index partner_holidays_partner_idx on public.partner_holidays (partner_id, from_date);

create trigger partners_touch before update on public.partners
for each row execute function private.touch_updated_at();
create trigger partner_private_touch before update on public.partner_private
for each row execute function private.touch_updated_at();

-- ---------------------------------------------------------------- members
create table public.partner_members (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.member_role not null,
  status public.member_status not null default 'active',
  employee_code text not null check (employee_code ~ '^EMP-[0-9]{2,}$'),
  can_edit_prices boolean not null default false,
  can_send_quotes boolean not null default false,
  can_see_customer_phone boolean not null default false,
  invited_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (partner_id, user_id),
  unique (partner_id, employee_code)
);
-- Exactly one active owner per shop (the RPCs guarantee at least one).
create unique index partner_members_one_owner_idx on public.partner_members (partner_id)
  where role = 'owner' and status = 'active';
create index partner_members_user_idx on public.partner_members (user_id, partner_id) where status = 'active';
create index partner_members_invited_by_idx on public.partner_members (invited_by);
create trigger partner_members_touch before update on public.partner_members
for each row execute function private.touch_updated_at();

-- Permission check used by every shop policy and RPC. Encodes the roles
-- table in DECISIONS.md. Paused/removed members get nothing, immediately.
--   view_shop, view_orders, respond_requests, send_quotes, update_orders,
--   edit_prices, edit_hours, edit_profile, see_customer_phone,
--   view_money, manage_staff, manage_documents
create function private.has_shop_permission(p_partner uuid, p_perm text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select case p_perm
      when 'view_shop' then true
      when 'view_orders' then m.role in ('owner', 'manager', 'staff')
      when 'respond_requests' then m.role in ('owner', 'manager', 'staff')
      when 'update_orders' then m.role in ('owner', 'manager', 'staff')
      when 'send_quotes' then m.role in ('owner', 'manager') or (m.role = 'staff' and m.can_send_quotes)
      when 'edit_prices' then m.role = 'owner' or (m.role = 'manager' and m.can_edit_prices)
      when 'edit_hours' then m.role in ('owner', 'manager')
      when 'edit_profile' then m.role in ('owner', 'manager')
      when 'see_customer_phone' then m.role = 'owner' or (m.role in ('manager', 'staff') and m.can_see_customer_phone)
      when 'view_money' then m.role = 'owner'
      when 'manage_staff' then m.role = 'owner'
      when 'manage_documents' then m.role = 'owner'
      else false
    end
    from public.partner_members m
    where m.partner_id = p_partner
      and m.user_id = (select auth.uid())
      and m.status = 'active'
  ), false);
$$;
revoke execute on function private.has_shop_permission(uuid, text) from public;
grant execute on function private.has_shop_permission(uuid, text) to authenticated;

-- ---------------------------------------------------------------- invites
create table public.partner_invites (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  phone text not null check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  role public.member_role not null check (role <> 'owner'),
  can_edit_prices boolean not null default false,
  can_send_quotes boolean not null default false,
  can_see_customer_phone boolean not null default false,
  code_hash text not null,                      -- sha256 of the code; the code is shown once
  expires_at timestamptz not null default now() + interval '48 hours',
  created_by uuid references auth.users (id) on delete set null,
  accepted_by uuid references auth.users (id) on delete set null,
  accepted_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index partner_invites_partner_idx on public.partner_invites (partner_id, created_at desc);
create index partner_invites_code_idx on public.partner_invites (code_hash) where accepted_at is null and revoked_at is null;
create index partner_invites_created_by_idx on public.partner_invites (created_by);
create index partner_invites_accepted_by_idx on public.partner_invites (accepted_by);

-- ---------------------------------------------------------------- documents
create table public.partner_documents (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  kind public.doc_kind not null,
  storage_path text not null check (storage_path ~ '^[0-9a-f-]{36}/'),  -- partner-docs/<partner_id>/...
  status public.doc_status not null default 'pending',
  review_note text check (length(review_note) <= 500),
  uploaded_by uuid default auth.uid() references auth.users (id) on delete set null,
  reviewed_by uuid references auth.users (id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);
create index partner_documents_partner_idx on public.partner_documents (partner_id);
create index partner_documents_uploaded_by_idx on public.partner_documents (uploaded_by);
create index partner_documents_reviewed_by_idx on public.partner_documents (reviewed_by);

-- ---------------------------------------------------------------- commission
-- Set only by the master admin (8-12 %, default 10 %). Applies from a date to
-- new orders; orders keep the rate they were created with. Minimum fee and
-- flat monthly plan are undecided: null = off.
create table public.commission_rates (
  id bigint generated always as identity primary key,
  partner_id uuid not null references public.partners (id) on delete cascade,
  rate_bps integer not null check (rate_bps between 800 and 1200),
  min_fee_paise bigint check (min_fee_paise >= 0),
  flat_monthly_paise bigint check (flat_monthly_paise >= 0),
  effective_from date not null,
  set_by uuid references auth.users (id) on delete set null,
  reason text not null check (length(btrim(reason)) between 2 and 500),
  created_at timestamptz not null default now(),
  unique (partner_id, effective_from)
);
create index commission_rates_set_by_idx on public.commission_rates (set_by);

create table public.partner_agreements (
  id bigint generated always as identity primary key,
  partner_id uuid not null references public.partners (id) on delete cascade,
  version text not null check (length(btrim(version)) between 1 and 20),
  rate_bps integer not null,              -- the rate the owner agreed to
  accepted_by uuid not null references auth.users (id),
  accepted_at timestamptz not null default now(),
  device_info jsonb not null default '{}'
);
create index partner_agreements_partner_idx on public.partner_agreements (partner_id, accepted_at desc);
create index partner_agreements_accepted_by_idx on public.partner_agreements (accepted_by);

-- Rate on a given IST date (latest effective_from on or before it).
create function private.commission_rate_on(p_partner uuid, p_day date)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select rate_bps from public.commission_rates
  where partner_id = p_partner and effective_from <= p_day
  order by effective_from desc limit 1;
$$;
revoke execute on function private.commission_rate_on(uuid, date) from public, anon, authenticated;

-- ---------------------------------------------------------------- RLS
alter table public.partners enable row level security;
alter table public.partner_private enable row level security;
alter table public.partner_categories enable row level security;
alter table public.partner_hours enable row level security;
alter table public.partner_holidays enable row level security;
alter table public.partner_members enable row level security;
alter table public.partner_invites enable row level security;
alter table public.partner_documents enable row level security;
alter table public.commission_rates enable row level security;
alter table public.partner_agreements enable row level security;

-- Is this shop visible to the public? (helper keeps child-table policies short)
create function private.is_live_shop(p_partner uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.partners where id = p_partner and status = 'live');
$$;
revoke execute on function private.is_live_shop(uuid) from public;
grant execute on function private.is_live_shop(uuid) to anon, authenticated;

-- partners: public reads live shops; members read their own; admins all.
create policy "Anon reads live shops" on public.partners for select to anon
  using (status = 'live');
create policy "Live shops, own shops, or admin" on public.partners for select to authenticated
  using (status = 'live' or (select private.has_shop_permission(id, 'view_shop')) or (select private.is_admin()));
create policy "Owner and manager edit the shop profile" on public.partners for update to authenticated
  using ((select private.has_shop_permission(id, 'edit_profile')))
  with check ((select private.has_shop_permission(id, 'edit_profile')));
revoke all on table public.partners from anon, authenticated;
grant select on table public.partners to anon, authenticated;
-- Status, verification, review and metrics columns are not in this list:
-- only admin RPCs and system functions change them.
grant update (shop_name, description, area_id, address, landmark, lat, lng, phone_public, languages, serves,
              home_measurement_enabled, home_measurement_radius_km, home_measurement_fee_paise,
              pickup_enabled, pickup_radius_km, pickup_fee_paise, express_enabled, express_surcharge_pct,
              accepting_requests, hold_policy, token_paise, women_tailors_declared)
  on table public.partners to authenticated;

create policy "Owner reads private shop details; admins read all" on public.partner_private for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'manage_documents')) or (select private.is_admin()));
create policy "Owner edits private shop details" on public.partner_private for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'manage_documents')))
  with check ((select private.has_shop_permission(partner_id, 'manage_documents')));
revoke all on table public.partner_private from anon, authenticated;
grant select on table public.partner_private to authenticated;
grant update (upi_id, gst_number, udyam_number) on table public.partner_private to authenticated;

-- categories, hours, holidays: public for live shops; edited by the shop.
create policy "Anon reads live shop categories" on public.partner_categories for select to anon
  using ((select private.is_live_shop(partner_id)));
create policy "Shop categories visible like the shop" on public.partner_categories for select to authenticated
  using ((select private.is_live_shop(partner_id)) or (select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Owner and manager add categories" on public.partner_categories for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_profile')));
create policy "Owner and manager remove categories" on public.partner_categories for delete to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_profile')));
revoke all on table public.partner_categories from anon, authenticated;
grant select on table public.partner_categories to anon, authenticated;
grant insert, delete on table public.partner_categories to authenticated;

create policy "Anon reads live shop hours" on public.partner_hours for select to anon
  using ((select private.is_live_shop(partner_id)));
create policy "Shop hours visible like the shop" on public.partner_hours for select to authenticated
  using ((select private.is_live_shop(partner_id)) or (select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Owner and manager add hours" on public.partner_hours for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_hours')));
create policy "Owner and manager change hours" on public.partner_hours for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_hours')))
  with check ((select private.has_shop_permission(partner_id, 'edit_hours')));
create policy "Owner and manager remove hours" on public.partner_hours for delete to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_hours')));
revoke all on table public.partner_hours from anon, authenticated;
grant select on table public.partner_hours to anon, authenticated;
grant insert (partner_id, weekday, opens, closes), update (weekday, opens, closes), delete on table public.partner_hours to authenticated;

create policy "Anon reads live shop holidays" on public.partner_holidays for select to anon
  using ((select private.is_live_shop(partner_id)));
create policy "Shop holidays visible like the shop" on public.partner_holidays for select to authenticated
  using ((select private.is_live_shop(partner_id)) or (select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Owner and manager add holidays" on public.partner_holidays for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_hours')));
create policy "Owner and manager change holidays" on public.partner_holidays for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_hours')))
  with check ((select private.has_shop_permission(partner_id, 'edit_hours')));
create policy "Owner and manager remove holidays" on public.partner_holidays for delete to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_hours')));
revoke all on table public.partner_holidays from anon, authenticated;
grant select on table public.partner_holidays to anon, authenticated;
grant insert (partner_id, from_date, to_date, note), update (from_date, to_date, note), delete on table public.partner_holidays to authenticated;

-- members: everyone in the shop sees the team; changes only through RPCs.
create policy "Shop members see their team; admins see all" on public.partner_members for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
revoke all on table public.partner_members from anon, authenticated;
grant select on table public.partner_members to authenticated;

create policy "Owner sees invites; admins see all" on public.partner_invites for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'manage_staff')) or (select private.is_admin()));
revoke all on table public.partner_invites from anon, authenticated;
grant select (id, partner_id, phone, role, can_edit_prices, can_send_quotes, can_see_customer_phone,
              expires_at, created_by, accepted_by, accepted_at, revoked_at, created_at)
  on table public.partner_invites to authenticated;   -- never code_hash

create policy "Owner and admins read documents" on public.partner_documents for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'manage_documents')) or (select private.is_admin()));
create policy "Owner uploads documents" on public.partner_documents for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'manage_documents'))
              and status = 'pending' and uploaded_by = (select auth.uid()));
create policy "Owner removes pending documents" on public.partner_documents for delete to authenticated
  using ((select private.has_shop_permission(partner_id, 'manage_documents')) and status = 'pending');
revoke all on table public.partner_documents from anon, authenticated;
grant select on table public.partner_documents to authenticated;
grant insert (partner_id, kind, storage_path, uploaded_by), delete on table public.partner_documents to authenticated;

create policy "Owner and admins read commission rates" on public.commission_rates for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_money')) or (select private.is_admin()));
revoke all on table public.commission_rates from anon, authenticated;
grant select on table public.commission_rates to authenticated;

create policy "Owner and admins read agreements" on public.partner_agreements for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_money')) or (select private.is_admin()));
revoke all on table public.partner_agreements from anon, authenticated;
grant select on table public.partner_agreements to authenticated;

-- ---------------------------------------------------------------- triggers
-- A live shop that changes its name or address goes back to admin review
-- (the listing stays up). Turning the women-tailors declaration off clears
-- the badge; turning it on waits for admin.
create function private.partners_guard_changes()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if old.status = 'live' and (new.shop_name is distinct from old.shop_name
      or new.address is distinct from old.address
      or new.area_id is distinct from old.area_id) then
    new.review_requested_at := now();
  end if;
  if new.women_tailors_declared is distinct from old.women_tailors_declared then
    new.women_tailors_verified_at := null;
  end if;
  return new;
end;
$$;
revoke execute on function private.partners_guard_changes() from public, anon, authenticated;
create trigger partners_guard_changes before update on public.partners
for each row execute function private.partners_guard_changes();

-- ---------------------------------------------------------------- RPCs
-- Public functions are the app's API (POST /rest/v1/rpc/<name>). Each one is
-- security definer with its own checks, callable by signed-in users only.

create function private.require_user()
returns uuid
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v uuid := (select auth.uid());
begin
  if v is null then
    raise exception 'sign in required' using errcode = '42501';
  end if;
  return v;
end;
$$;
revoke execute on function private.require_user() from public, anon, authenticated;

create function private.require_perm(p_partner uuid, p_perm text)
returns void
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if not coalesce(private.has_shop_permission(p_partner, p_perm), false) then
    raise exception 'not allowed: %', p_perm using errcode = '42501';
  end if;
end;
$$;
revoke execute on function private.require_perm(uuid, text) from public, anon, authenticated;

create function private.require_super_admin()
returns void
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if not coalesce(private.is_super_admin(), false) then
    raise exception 'super admin with MFA required' using errcode = '42501';
  end if;
end;
$$;
revoke execute on function private.require_super_admin() from public, anon, authenticated;

create function private.next_employee_code(p_partner uuid)
returns text
language sql
security invoker
set search_path = ''
as $$
  select 'EMP-' || lpad((coalesce(max(substr(employee_code, 5)::int), 0) + 1)::text, 2, '0')
  from public.partner_members where partner_id = p_partner;
$$;
revoke execute on function private.next_employee_code(uuid) from public, anon, authenticated;

-- Register a shop: draft status, caller becomes owner EMP-01, default 10 %.
-- Requires a verified mobile (WhatsApp OTP).
create function public.create_shop(
  p_shop_name text, p_area_id integer, p_address text, p_category_ids smallint[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_city smallint;
  v_id uuid;
  v_slug text;
begin
  if not exists (select 1 from public.profiles where id = v_user and phone is not null) then
    raise exception 'verify your mobile number first' using errcode = 'P0001';
  end if;
  select city_id into v_city from public.areas where id = p_area_id and active;
  if v_city is null then
    raise exception 'unknown area' using errcode = 'P0001';
  end if;
  if coalesce(cardinality(p_category_ids), 0) = 0 then
    raise exception 'choose at least one service category' using errcode = 'P0001';
  end if;
  v_slug := trim(both '-' from regexp_replace(lower(p_shop_name), '[^a-z0-9]+', '-', 'g'));
  v_slug := case when v_slug = '' then 'shop' else left(v_slug, 50) end
            || '-' || substr(md5(gen_random_uuid()::text), 1, 5);

  insert into public.partners (slug, shop_name, city_id, area_id, address)
  values (v_slug, p_shop_name, v_city, p_area_id, p_address)
  returning id into v_id;
  insert into public.partner_private (partner_id) values (v_id);
  insert into public.partner_categories (partner_id, category_id)
  select v_id, c.id from public.service_categories c where c.id = any (p_category_ids) and c.active;
  insert into public.partner_members (partner_id, user_id, role, employee_code)
  values (v_id, v_user, 'owner', 'EMP-01');
  insert into public.commission_rates (partner_id, rate_bps, effective_from, reason)
  values (v_id, 1000, (now() at time zone 'Asia/Kolkata')::date, 'default rate at registration');
  return v_id;
end;
$$;

-- Owner accepts the commission agreement at the current rate.
create function public.accept_agreement(p_partner uuid, p_version text, p_device_info jsonb default '{}')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_rate integer;
begin
  perform private.require_perm(p_partner, 'view_money');
  v_rate := private.commission_rate_on(p_partner, (now() at time zone 'Asia/Kolkata')::date);
  insert into public.partner_agreements (partner_id, version, rate_bps, accepted_by, device_info)
  values (p_partner, p_version, v_rate, v_user, coalesce(p_device_info, '{}'));
end;
$$;

-- True when the owner must (re-)accept: never accepted, or the rate went up
-- since the last acceptance.
create function public.agreement_needed(p_partner uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_last integer;
begin
  perform private.require_perm(p_partner, 'view_money');
  select rate_bps into v_last from public.partner_agreements
  where partner_id = p_partner order by accepted_at desc, id desc limit 1;
  return v_last is null
      or v_last < coalesce(private.commission_rate_on(p_partner, (now() at time zone 'Asia/Kolkata')::date), 0);
end;
$$;

-- Owner sends the shop for verification.
create function public.submit_shop(p_partner uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_user();
  perform private.require_perm(p_partner, 'manage_documents');
  if not exists (select 1 from public.partners where id = p_partner and status in ('draft', 'rejected')) then
    raise exception 'only a draft or rejected shop can be submitted' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.partner_hours where partner_id = p_partner) then
    raise exception 'add opening hours first' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.partner_agreements where partner_id = p_partner) then
    raise exception 'accept the partner agreement first' using errcode = 'P0001';
  end if;
  update public.partners set status = 'submitted', submitted_at = now(), status_reason = null
  where id = p_partner;
end;
$$;

-- Invite a person by mobile number. Returns the one-time code (8 characters,
-- no look-alike letters); only its hash is stored. Accepting also requires
-- the invitee's verified mobile to match, so a leaked code alone is useless.
create function public.create_invite(
  p_partner uuid, p_phone text, p_role public.member_role,
  p_can_edit_prices boolean default false, p_can_send_quotes boolean default false,
  p_can_see_customer_phone boolean default false
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_code text := '';
  i int;
begin
  perform private.require_perm(p_partner, 'manage_staff');
  if p_role = 'owner' then
    raise exception 'ownership is transferred by admin, not invited' using errcode = 'P0001';
  end if;
  for i in 1..8 loop
    v_code := v_code || substr(v_alphabet, 1 + (get_byte(extensions.gen_random_bytes(1), 0) % length(v_alphabet)), 1);
  end loop;
  insert into public.partner_invites (partner_id, phone, role, can_edit_prices, can_send_quotes,
                                      can_see_customer_phone, code_hash, created_by)
  values (p_partner, p_phone, p_role, p_can_edit_prices, p_can_send_quotes, p_can_see_customer_phone,
          encode(extensions.digest(v_code, 'sha256'), 'hex'), v_user);
  return v_code;
end;
$$;

create function public.revoke_invite(p_invite uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_partner uuid;
begin
  perform private.require_user();
  select partner_id into v_partner from public.partner_invites where id = p_invite;
  perform private.require_perm(v_partner, 'manage_staff');
  update public.partner_invites set revoked_at = now()
  where id = p_invite and accepted_at is null and revoked_at is null;
end;
$$;

-- Join a shop with an invite code. Returns the shop id.
create function public.accept_invite(p_code text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_phone text;
  inv public.partner_invites%rowtype;
begin
  select phone into v_phone from public.profiles where id = v_user;
  if v_phone is null then
    raise exception 'verify your mobile number first' using errcode = 'P0001';
  end if;
  select * into inv from public.partner_invites
  where code_hash = encode(extensions.digest(upper(btrim(p_code)), 'sha256'), 'hex')
    and phone = v_phone and accepted_at is null and revoked_at is null and expires_at > now()
  for update;
  if inv.id is null then
    raise exception 'invite code not valid for this number' using errcode = 'P0001';
  end if;
  -- Serialise EMP numbering per shop.
  perform 1 from public.partners where id = inv.partner_id for update;
  insert into public.partner_members (partner_id, user_id, role, status, employee_code,
                                      can_edit_prices, can_send_quotes, can_see_customer_phone, invited_by)
  values (inv.partner_id, v_user, inv.role, 'active', private.next_employee_code(inv.partner_id),
          inv.can_edit_prices, inv.can_send_quotes, inv.can_see_customer_phone, inv.created_by)
  on conflict (partner_id, user_id) do update
    set role = excluded.role, status = 'active', can_edit_prices = excluded.can_edit_prices,
        can_send_quotes = excluded.can_send_quotes, can_see_customer_phone = excluded.can_see_customer_phone,
        invited_by = excluded.invited_by
    where public.partner_members.role <> 'owner';   -- keeps their old EMP code
  update public.partner_invites set accepted_by = v_user, accepted_at = now() where id = inv.id;
  return inv.partner_id;
end;
$$;

-- Owner changes a member's role, toggles or status (pause / remove / reactivate).
create function public.update_member(
  p_member uuid, p_role public.member_role, p_status public.member_status,
  p_can_edit_prices boolean, p_can_send_quotes boolean, p_can_see_customer_phone boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  m public.partner_members%rowtype;
begin
  perform private.require_user();
  select * into m from public.partner_members where id = p_member;
  perform private.require_perm(m.partner_id, 'manage_staff');
  if m.role = 'owner' or p_role = 'owner' then
    raise exception 'ownership is changed by admin only' using errcode = 'P0001';
  end if;
  update public.partner_members
  set role = p_role, status = p_status, can_edit_prices = p_can_edit_prices,
      can_send_quotes = p_can_send_quotes, can_see_customer_phone = p_can_see_customer_phone
  where id = p_member;
end;
$$;

-- A member leaves a shop themselves (not the owner).
create function public.leave_shop(p_partner uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
begin
  if exists (select 1 from public.partner_members where partner_id = p_partner and user_id = v_user and role = 'owner') then
    raise exception 'an owner cannot leave; ask admin to transfer ownership' using errcode = 'P0001';
  end if;
  update public.partner_members set status = 'removed'
  where partner_id = p_partner and user_id = v_user;
end;
$$;

-- ---- admin RPCs (super admin + MFA; every change audited with a reason)

create function public.admin_set_shop_status(p_partner uuid, p_status public.partner_status, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old_status public.partner_status;
begin
  perform private.require_super_admin();
  if coalesce(length(btrim(p_reason)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  select status into old_status from public.partners where id = p_partner for update;
  if old_status is null then
    raise exception 'unknown shop' using errcode = 'P0001';
  end if;
  if not (
       (old_status = 'submitted' and p_status in ('under_review', 'live', 'rejected'))
    or (old_status = 'under_review' and p_status in ('live', 'rejected'))
    or (old_status = 'live' and p_status in ('suspended', 'closed'))
    or (old_status = 'suspended' and p_status in ('live', 'closed'))
    or (old_status = 'rejected' and p_status = 'closed')
    or (old_status = 'draft' and p_status = 'closed')
  ) then
    raise exception 'cannot move a shop from % to %', old_status, p_status using errcode = 'P0001';
  end if;
  update public.partners
  set status = p_status, status_reason = p_reason,
      verified_at = case when p_status = 'live' then coalesce(verified_at, now()) else verified_at end,
      review_requested_at = case when p_status = 'live' then null else review_requested_at end
  where id = p_partner;
  perform private.audit('shop_status', 'partners', p_partner::text,
    jsonb_build_object('status', old_status), jsonb_build_object('status', p_status), p_reason);
end;
$$;

-- Clears "changed while live" after the admin has looked at the new details.
create function public.admin_clear_shop_review(p_partner uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  update public.partners set review_requested_at = null where id = p_partner;
  perform private.audit('shop_review_cleared', 'partners', p_partner::text, null, null, p_reason);
end;
$$;

create function public.admin_verify_women_tailors(p_partner uuid, p_verified boolean, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  if p_verified and not exists (select 1 from public.partners where id = p_partner and women_tailors_declared) then
    raise exception 'the shop has not declared women tailors' using errcode = 'P0001';
  end if;
  update public.partners
  set women_tailors_verified_at = case when p_verified then now() end
  where id = p_partner;
  perform private.audit('women_tailors_verified', 'partners', p_partner::text, null,
    jsonb_build_object('verified', p_verified), p_reason);
end;
$$;

create function public.admin_set_commission(
  p_partner uuid, p_rate_bps integer, p_effective_from date, p_reason text,
  p_min_fee_paise bigint default null, p_flat_monthly_paise bigint default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_old integer;
begin
  perform private.require_super_admin();
  if p_effective_from < (now() at time zone 'Asia/Kolkata')::date then
    raise exception 'a new rate cannot start in the past' using errcode = 'P0001';
  end if;
  v_old := private.commission_rate_on(p_partner, p_effective_from);
  insert into public.commission_rates (partner_id, rate_bps, min_fee_paise, flat_monthly_paise, effective_from, set_by, reason)
  values (p_partner, p_rate_bps, p_min_fee_paise, p_flat_monthly_paise, p_effective_from, v_user, p_reason)
  on conflict (partner_id, effective_from) do update
    set rate_bps = excluded.rate_bps, min_fee_paise = excluded.min_fee_paise,
        flat_monthly_paise = excluded.flat_monthly_paise, set_by = excluded.set_by, reason = excluded.reason;
  perform private.audit('commission_set', 'partners', p_partner::text,
    jsonb_build_object('rate_bps', v_old),
    jsonb_build_object('rate_bps', p_rate_bps, 'effective_from', p_effective_from,
                       'min_fee_paise', p_min_fee_paise, 'flat_monthly_paise', p_flat_monthly_paise),
    p_reason);
end;
$$;

-- Lost phone / sale of the shop: admin moves ownership after an ID check.
-- The new owner must already have an account with a verified mobile.
create function public.admin_transfer_ownership(p_partner uuid, p_new_owner uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old uuid;
begin
  perform private.require_super_admin();
  if not exists (select 1 from public.profiles where id = p_new_owner and phone is not null) then
    raise exception 'new owner needs an account with a verified mobile' using errcode = 'P0001';
  end if;
  perform 1 from public.partners where id = p_partner for update;
  select user_id into v_old from public.partner_members
  where partner_id = p_partner and role = 'owner' and status = 'active';
  update public.partner_members set status = 'removed'
  where partner_id = p_partner and role = 'owner' and status = 'active';
  insert into public.partner_members (partner_id, user_id, role, status, employee_code)
  values (p_partner, p_new_owner, 'owner', 'active', private.next_employee_code(p_partner))
  on conflict (partner_id, user_id) do update
    set role = 'owner', status = 'active', can_edit_prices = false, can_send_quotes = false, can_see_customer_phone = false;
  perform private.audit('ownership_transferred', 'partners', p_partner::text,
    jsonb_build_object('owner', v_old), jsonb_build_object('owner', p_new_owner), p_reason);
end;
$$;

create function public.admin_review_document(p_document uuid, p_status public.doc_status, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
begin
  perform private.require_super_admin();
  update public.partner_documents
  set status = p_status, review_note = p_note, reviewed_by = v_user, reviewed_at = now()
  where id = p_document;
  perform private.audit('document_reviewed', 'partner_documents', p_document::text, null,
    jsonb_build_object('status', p_status), p_note);
end;
$$;

-- Only signed-in users may call the RPCs (each also checks permissions).
do $$
declare
  f text;
begin
  foreach f in array array[
    'public.create_shop(text, integer, text, smallint[])',
    'public.accept_agreement(uuid, text, jsonb)',
    'public.agreement_needed(uuid)',
    'public.submit_shop(uuid)',
    'public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean)',
    'public.revoke_invite(uuid)',
    'public.accept_invite(text)',
    'public.update_member(uuid, public.member_role, public.member_status, boolean, boolean, boolean)',
    'public.leave_shop(uuid)',
    'public.admin_set_shop_status(uuid, public.partner_status, text)',
    'public.admin_clear_shop_review(uuid, text)',
    'public.admin_verify_women_tailors(uuid, boolean, text)',
    'public.admin_set_commission(uuid, integer, date, text, bigint, bigint)',
    'public.admin_transfer_ownership(uuid, uuid, text)',
    'public.admin_review_document(uuid, public.doc_status, text)'
  ] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end;
$$;
