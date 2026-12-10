-- Section 5 step 2: the shop page carries what booking needs.
--   shop_profile() adds the shop's app-booking discount (the banner and the
--   estimate) and each service's flow (only quick-job services are booked in
--   this section; custom orders and stock come later). Same signature and
--   security as before (invoker; live shops only).

create or replace function public.shop_profile(p_partner uuid)
returns jsonb
language sql
stable
security invoker
set search_path = ''
begin atomic
  select jsonb_build_object(
    'id', p.id,
    'slug', p.slug,
    'shop_name', p.shop_name,
    'description', p.description,
    'area_id', p.area_id,
    'area_name', ar.name,
    'city_name', ci.name,
    'address', p.address,
    'landmark', p.landmark,
    'lat', coalesce(p.lat, ar.lat),
    'lng', coalesce(p.lng, ar.lng),
    'phone', p.phone_public,
    'languages', to_jsonb(p.languages),
    'serves', to_jsonb(p.serves),
    'home_measurement', p.home_measurement_enabled,
    'home_measurement_fee_paise', p.home_measurement_fee_paise,
    'home_measurement_radius_km', p.home_measurement_radius_km,
    'pickup', p.pickup_enabled,
    'pickup_fee_paise', p.pickup_fee_paise,
    'pickup_radius_km', p.pickup_radius_km,
    'express', p.express_enabled,
    'express_surcharge_pct', p.express_surcharge_pct,
    'accepting_requests', p.accepting_requests,
    'women_tailors_verified', p.women_tailors_verified_at is not null,
    'rating_avg', p.rating_avg,
    'rating_count', p.rating_count,
    'reply_rate_pct', p.reply_rate_pct,
    'reply_p50_minutes', p.reply_p50_minutes,
    'on_time_pct', p.on_time_pct,
    'app_discount_pct', p.app_discount_pct,
    'category_ids', coalesce((
      select jsonb_agg(pc.category_id order by c.sort)
      from public.partner_categories pc join public.service_categories c on c.id = pc.category_id
      where pc.partner_id = p.id
    ), '[]'),
    'hours', coalesce((
      select jsonb_agg(jsonb_build_object('weekday', h.weekday, 'opens', h.opens, 'closes', h.closes)
                       order by h.weekday, h.opens)
      from public.partner_hours h where h.partner_id = p.id
    ), '[]'),
    -- Holidays that are on now or start in the next 60 days.
    'holidays', coalesce((
      select jsonb_agg(jsonb_build_object('from', hd.from_date, 'to', hd.to_date, 'note', hd.note) order by hd.from_date)
      from public.partner_holidays hd
      where hd.partner_id = p.id
        and hd.to_date >= (now() at time zone 'Asia/Kolkata')::date
        and hd.from_date <= (now() at time zone 'Asia/Kolkata')::date + 60
    ), '[]'),
    'services', coalesce((
      select jsonb_agg(jsonb_build_object(
          'id', s.id,
          'category_id', s.category_id,
          'flow_type', s.flow_type,
          'name', coalesce(case when s.custom_name is not null then jsonb_build_object('en', s.custom_name) end, g.name),
          'pricing_mode', s.pricing_mode,
          'price_paise', s.price_paise,
          'turnaround_days', s.turnaround_days,
          'express_allowed', s.express_allowed,
          'earliest_ready', public.earliest_ready_date(s.id)
        ) order by c.sort, g.sort nulls last, s.price_paise nulls last, s.id)
      from public.services s
      join public.service_categories c on c.id = s.category_id
      left join public.garment_types g on g.id = s.garment_type_id
      where s.partner_id = p.id and s.active
    ), '[]'),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
          'id', i.id,
          'category_id', i.category_id,
          'name', i.name,
          'price_paise', i.price_paise,
          'unit', i.unit,
          'stock_status', i.stock_status
        ) order by i.stock_status = 'out', i.name)
      from public.catalogue_items i
      where i.partner_id = p.id and i.active
    ), '[]'),
    -- Visible reviews per star, 5 down to 1.
    'rating_bars', (
      select jsonb_build_array(
        count(*) filter (where r.rating = 5), count(*) filter (where r.rating = 4),
        count(*) filter (where r.rating = 3), count(*) filter (where r.rating = 2),
        count(*) filter (where r.rating = 1))
      from public.reviews r where r.partner_id = p.id
    ),
    'reviews', coalesce((
      select jsonb_agg(x.j order by x.created_at desc)
      from (
        select r.created_at, jsonb_build_object(
          'id', r.id, 'rating', r.rating, 'body', r.body, 'reviewer_name', r.reviewer_name,
          'photo_count', cardinality(r.photos), 'created_at', r.created_at,
          'partner_reply', r.partner_reply, 'reply_at', r.reply_at) as j
        from public.reviews r where r.partner_id = p.id
        order by r.created_at desc limit 3
      ) x
    ), '[]')
  )
  from public.partners p
  join public.areas ar on ar.id = p.area_id
  join public.cities ci on ci.id = p.city_id
  where p.id = p_partner and p.status = 'live';
end;

revoke execute on function public.shop_profile(uuid) from public;
grant execute on function public.shop_profile(uuid) to anon, authenticated;
