-- Section 3 step 5: saved shops (favourites).
-- Decisions (user, 2026-12-08):
--   - customers save shops from the shop page and from shop cards;
--   - saving work photos comes later, with the work-photo gallery;
--   - private: only the customer sees their saves. No counts or names to
--     shops, the public or admins (no admin policy);
--   - a shop that stops being live drops out of the list but the save is
--     kept, so it comes back if the shop goes live again.

create table public.favourite_shops (
  customer_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  partner_id uuid not null references public.partners (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (customer_id, partner_id)
);
comment on table public.favourite_shops is 'Shops a customer saved. Private to the customer; never shown to the shop.';
-- The primary key covers lookups by customer; this one serves the partner
-- foreign key (cascade on partner delete).
create index favourite_shops_partner_idx on public.favourite_shops (partner_id);

alter table public.favourite_shops enable row level security;

create policy "Customers see their saved shops" on public.favourite_shops for select to authenticated
  using (customer_id = (select auth.uid()));
create policy "Customers save live shops as themselves" on public.favourite_shops for insert to authenticated
  with check (customer_id = (select auth.uid()) and (select private.is_live_shop(partner_id)));
create policy "Customers remove their saved shops" on public.favourite_shops for delete to authenticated
  using (customer_id = (select auth.uid()));

revoke all on public.favourite_shops from anon, authenticated;
grant select, insert, delete on public.favourite_shops to authenticated;

-- The caller's saved shops that are live now, newest save first, with the
-- same columns as discover_shops() so the app shows them with the same card.
-- Distance is from the given area's centre. Security invoker: RLS limits the
-- rows to the caller's own saves and to live shops.
create function public.saved_shops(p_area integer)
returns table (
  id uuid,
  slug text,
  shop_name text,
  area_id integer,
  area_name jsonb,
  distance_m integer,
  category_ids smallint[],
  rating_avg numeric,
  rating_count integer,
  reply_rate_pct smallint,
  reply_p50_minutes integer,
  on_time_pct smallint,
  women_tailors_verified boolean,
  open_now boolean,
  accepting_requests boolean,
  home_measurement boolean,
  pickup boolean,
  express boolean,
  saved_at timestamptz
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  with origin as (
    select a.lat, a.lng from public.areas a where a.id = p_area
  ),
  now_ist as (
    select (now() at time zone 'Asia/Kolkata') as t
  )
  select
    p.id, p.slug, p.shop_name, p.area_id, ar.name,
    public.distance_m(
      (select o.lat from origin o), (select o.lng from origin o),
      coalesce(p.lat, ar.lat), coalesce(p.lng, ar.lng)
    ),
    array(
      select pc.category_id from public.partner_categories pc where pc.partner_id = p.id order by pc.category_id
    ),
    p.rating_avg, p.rating_count, p.reply_rate_pct, p.reply_p50_minutes, p.on_time_pct,
    p.women_tailors_verified_at is not null,
    (
      exists (
        select 1 from public.partner_hours h, now_ist n
        where h.partner_id = p.id
          and h.weekday = extract(isodow from n.t)
          and n.t::time >= h.opens and n.t::time < h.closes
      )
      and not exists (
        select 1 from public.partner_holidays hd, now_ist n
        where hd.partner_id = p.id and n.t::date between hd.from_date and hd.to_date
      )
    ),
    p.accepting_requests,
    p.home_measurement_enabled,
    p.pickup_enabled,
    p.express_enabled,
    f.created_at
  from public.favourite_shops f
  join public.partners p on p.id = f.partner_id
  join public.areas ar on ar.id = p.area_id
  where f.customer_id = (select auth.uid())
    and p.status = 'live'
  order by f.created_at desc, p.shop_name
  limit 200;
end;

revoke execute on function public.saved_shops(integer) from public;
grant execute on function public.saved_shops(integer) to authenticated;
