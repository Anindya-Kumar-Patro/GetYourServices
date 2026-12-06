-- Section 3 step 1: discovery.
-- 1. A centre point per area, so the app can snap a coarse GPS fix to the
--    nearest area and the list can show distances. Approximate (drafted,
--    TODO verify on a map); only nearest-area detection and distances use it.
-- 2. discover_shops(): the one read the customer home and search use.
--    Security invoker: row-level security still decides what is visible;
--    the function adds status = 'live' so a shop member never sees their
--    own unpublished shop in the customer list.

alter table public.areas
  add column lat numeric(9, 6) check (lat between -90 and 90),
  add column lng numeric(9, 6) check (lng between -180 and 180),
  add constraint areas_lat_lng_together check ((lat is null) = (lng is null));

update public.areas a
set lat = v.lat, lng = v.lng
from (values
  ('saheed-nagar', 20.2896, 85.8447), ('nayapalli', 20.2962, 85.8094), ('chandrasekharpur', 20.3236, 85.8148),
  ('patia', 20.3545, 85.8195), ('jaydev-vihar', 20.2985, 85.8181), ('khandagiri', 20.2565, 85.7822),
  ('old-town', 20.2390, 85.8340), ('rasulgarh', 20.2925, 85.8600), ('bapuji-nagar', 20.2630, 85.8380),
  ('ashok-nagar', 20.2675, 85.8410), ('kharavela-nagar', 20.2720, 85.8400), ('bhoi-nagar', 20.2860, 85.8360),
  ('satya-nagar', 20.2800, 85.8350), ('vani-vihar', 20.2985, 85.8430), ('acharya-vihar', 20.3000, 85.8340),
  ('irc-village', 20.2920, 85.8180), ('sailashree-vihar', 20.3345, 85.8100), ('niladri-vihar', 20.3290, 85.8240),
  ('damana', 20.3420, 85.8230), ('baramunda', 20.2810, 85.7990), ('jagamara', 20.2560, 85.7900),
  ('patrapada', 20.2360, 85.7710), ('tamando', 20.2310, 85.7520), ('jharpada', 20.2730, 85.8550),
  ('laxmisagar', 20.2560, 85.8450), ('badagada', 20.2470, 85.8460), ('bjb-nagar', 20.2600, 85.8320),
  ('forest-park', 20.2680, 85.8250), ('bomikhal', 20.2810, 85.8560), ('mancheswar', 20.3080, 85.8600),
  ('palasuni', 20.3060, 85.8700), ('gandamunda', 20.2700, 85.7700), ('pokhariput', 20.2450, 85.8150),
  ('aiginia', 20.2430, 85.7980), ('dumduma', 20.2350, 85.7900), ('sundarpada', 20.2280, 85.8100),
  ('raghunathpur', 20.3600, 85.8400), ('siripur', 20.2880, 85.8020), ('gautam-nagar', 20.2510, 85.8410),
  ('nalco-nagar', 20.3310, 85.8350), ('kalinga-nagar', 20.2390, 85.7680), ('hanspal', 20.3150, 85.8900)
) as v(slug, lat, lng)
where a.slug = v.slug;

-- Great-circle distance in metres.
create function public.distance_m(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric)
returns integer
language sql
immutable
security invoker
set search_path = ''
begin atomic
  select round(2 * 6371000 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2)
    + cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)
  )))::integer;
end;

-- Live shops for the customer home and search.
--   p_area      the customer's area (distance is measured from its centre)
--   p_category  only shops offering this category (null = all)
--   p_query     shop name, area, service or garment name in any language
-- Order ("recommended"): open and accepting first, then distance band
-- (≤ 2 km, ≤ 5 km, further), then reply rate, rating, distance.
create function public.discover_shops(
  p_area integer,
  p_category smallint default null,
  p_query text default null,
  p_limit integer default 40
)
returns table (
  id uuid,
  slug text,
  shop_name text,
  area_id integer,
  area_name jsonb,
  distance_m integer,
  category_ids smallint[],
  from_price_paise bigint,
  rating_avg numeric,
  rating_count integer,
  reply_rate_pct smallint,
  reply_p50_minutes integer,
  on_time_pct smallint,
  women_tailors_verified boolean,
  open_now boolean,
  accepting_requests boolean
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  with origin as (
    select a.lat, a.lng from public.areas a where a.id = p_area
  ),
  needle as (
    select nullif(
      replace(replace(replace(lower(btrim(left(coalesce(p_query, ''), 60))), '\', '\\'), '%', '\%'), '_', '\_'),
      ''
    ) as q
  ),
  now_ist as (
    select (now() at time zone 'Asia/Kolkata') as t
  ),
  shops as (
    select
      p.id, p.slug, p.shop_name, p.area_id, ar.name as area_name,
      public.distance_m(
        (select o.lat from origin o), (select o.lng from origin o),
        coalesce(p.lat, ar.lat), coalesce(p.lng, ar.lng)
      ) as distance_m,
      array(
        select pc.category_id from public.partner_categories pc where pc.partner_id = p.id order by pc.category_id
      ) as category_ids,
      (
        select min(x.price) from (
          select s.price_paise as price from public.services s
          where s.partner_id = p.id and s.active and s.price_paise is not null
            and (p_category is null or s.category_id = p_category)
          union all
          select ci.price_paise from public.catalogue_items ci
          where ci.partner_id = p.id and ci.stock_status <> 'out'
            and (p_category is null or ci.category_id = p_category)
        ) x
      ) as from_price_paise,
      p.rating_avg, p.rating_count, p.reply_rate_pct, p.reply_p50_minutes, p.on_time_pct,
      p.women_tailors_verified_at is not null as women_tailors_verified,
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
      ) as open_now,
      p.accepting_requests
    from public.partners p
    join public.areas ar on ar.id = p.area_id
    where p.status = 'live'
      and p.city_id = (select a2.city_id from public.areas a2 where a2.id = p_area)
      and (p_category is null or exists (
        select 1 from public.partner_categories pc2 where pc2.partner_id = p.id and pc2.category_id = p_category
      ))
      and (
        (select n2.q from needle n2) is null
        or lower(p.shop_name) like '%' || (select n2.q from needle n2) || '%'
        or exists (
          select 1 from jsonb_each_text(ar.name) an where lower(an.value) like '%' || (select n2.q from needle n2) || '%'
        )
        or exists (
          select 1 from public.services s2
          left join public.garment_types g on g.id = s2.garment_type_id
          where s2.partner_id = p.id and s2.active
            and (
              lower(coalesce(s2.custom_name, '')) like '%' || (select n2.q from needle n2) || '%'
              or exists (
                select 1 from jsonb_each_text(coalesce(g.name, '{}')) gn
                where lower(gn.value) like '%' || (select n2.q from needle n2) || '%'
              )
            )
        )
        or exists (
          select 1 from public.partner_categories pc3
          join public.service_categories c on c.id = pc3.category_id
          cross join lateral jsonb_each_text(c.name) cn
          where pc3.partner_id = p.id and lower(cn.value) like '%' || (select n2.q from needle n2) || '%'
        )
        or exists (
          select 1 from public.catalogue_items ci2
          where ci2.partner_id = p.id and lower(ci2.name) like '%' || (select n2.q from needle n2) || '%'
        )
      )
  )
  select s.id, s.slug, s.shop_name, s.area_id, s.area_name, s.distance_m, s.category_ids, s.from_price_paise,
         s.rating_avg, s.rating_count, s.reply_rate_pct, s.reply_p50_minutes, s.on_time_pct,
         s.women_tailors_verified, s.open_now, s.accepting_requests
  from shops s
  order by
    (s.open_now and s.accepting_requests) desc,
    case when s.distance_m <= 2000 then 0 when s.distance_m <= 5000 then 1 else 2 end,
    s.reply_rate_pct desc nulls last,
    s.rating_avg desc nulls last,
    s.distance_m,
    s.shop_name
  limit least(greatest(coalesce(p_limit, 40), 1), 100);
end;

revoke execute on function public.distance_m(numeric, numeric, numeric, numeric) from public;
grant execute on function public.distance_m(numeric, numeric, numeric, numeric) to anon, authenticated;
revoke execute on function public.discover_shops(integer, smallint, text, integer) from public;
grant execute on function public.discover_shops(integer, smallint, text, integer) to anon, authenticated;
