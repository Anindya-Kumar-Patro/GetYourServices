-- Section 3 step 3: filters and sorts for discover_shops().
-- Replaces the step 1 function (new parameters, new columns):
--   - filters: women tailors verified, open now, home measurement, pickup,
--     express, minimum rating;
--   - sorts: recommended (default), nearest, rating, on_time, reply;
--   - the from-price column is gone: the user dropped "From ₹" on shop
--     cards (2026-12-07); prices live on the shop page price list;
--   - three new columns say what the shop offers (home measurement, pickup,
--     express), for the card and the filters.
-- Still security invoker + status = 'live' (see 20261206092555_discovery.sql).

drop function public.discover_shops(integer, smallint, text, integer);

create function public.discover_shops(
  p_area integer,
  p_category smallint default null,
  p_query text default null,
  p_sort text default 'recommended',
  p_women_tailors boolean default false,
  p_open_now boolean default false,
  p_home_measurement boolean default false,
  p_pickup boolean default false,
  p_express boolean default false,
  p_min_rating numeric default null,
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
  express boolean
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
      p.accepting_requests,
      p.home_measurement_enabled as home_measurement,
      p.pickup_enabled as pickup,
      p.express_enabled as express
    from public.partners p
    join public.areas ar on ar.id = p.area_id
    where p.status = 'live'
      and p.city_id = (select a2.city_id from public.areas a2 where a2.id = p_area)
      and (p_category is null or exists (
        select 1 from public.partner_categories pc2 where pc2.partner_id = p.id and pc2.category_id = p_category
      ))
      and (not coalesce(p_women_tailors, false) or p.women_tailors_verified_at is not null)
      and (not coalesce(p_home_measurement, false) or p.home_measurement_enabled)
      and (not coalesce(p_pickup, false) or p.pickup_enabled)
      and (not coalesce(p_express, false) or p.express_enabled)
      and (p_min_rating is null or p.rating_avg >= p_min_rating)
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
  select s.id, s.slug, s.shop_name, s.area_id, s.area_name, s.distance_m, s.category_ids,
         s.rating_avg, s.rating_count, s.reply_rate_pct, s.reply_p50_minutes, s.on_time_pct,
         s.women_tailors_verified, s.open_now, s.accepting_requests,
         s.home_measurement, s.pickup, s.express
  from shops s
  where not coalesce(p_open_now, false) or (s.open_now and s.accepting_requests)
  order by
    -- An explicit sort leads; for every other sort its keys are null and
    -- change nothing. Unknown values fall back to recommended.
    case when p_sort = 'nearest' then s.distance_m end,
    case when p_sort = 'rating' then s.rating_avg end desc nulls last,
    case when p_sort = 'rating' then s.rating_count end desc,
    case when p_sort = 'on_time' then s.on_time_pct end desc nulls last,
    case when p_sort = 'reply' then s.reply_rate_pct end desc nulls last,
    case when p_sort = 'reply' then s.reply_p50_minutes end nulls last,
    -- Recommended: open and accepting first, distance band (≤ 2 km, ≤ 5 km,
    -- further), then reply rate, rating, distance.
    (s.open_now and s.accepting_requests) desc,
    case when s.distance_m <= 2000 then 0 when s.distance_m <= 5000 then 1 else 2 end,
    s.reply_rate_pct desc nulls last,
    s.rating_avg desc nulls last,
    s.distance_m,
    s.shop_name
  limit least(greatest(coalesce(p_limit, 40), 1), 100);
end;

revoke execute on function public.discover_shops(integer, smallint, text, text, boolean, boolean, boolean, boolean, boolean, numeric, integer) from public;
grant execute on function public.discover_shops(integer, smallint, text, text, boolean, boolean, boolean, boolean, boolean, numeric, integer) to anon, authenticated;
