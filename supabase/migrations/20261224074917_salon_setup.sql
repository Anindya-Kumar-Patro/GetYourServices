-- Section 6 step 2: salon setup.
--   partners.shop_kind      hair_salon / beauty_parlour (beauty shops only)
--   partner_categories      a shop only offers categories of its own vertical
--   garment_types           salon menu templates: a suggested length and audience
--   create_shop             + kind and who the shop serves
--   my_shops, admin_shops   + vertical and kind, so the apps show the right screens
-- Who a salon serves reuses partners.serves (women / men; both = unisex).

-- ---------------------------------------------------------------- shop kind
-- Existing shops are tailors and laundries: vertical clothing, no kind.
alter table public.partners
  add column vertical text not null default 'clothing' check (vertical in ('clothing', 'beauty')),
  add column shop_kind text check (shop_kind in ('hair_salon', 'beauty_parlour')),
  add constraint partners_kind_matches_vertical check ((vertical = 'beauty') = (shop_kind is not null));
comment on column public.partners.vertical is
  'clothing (tailoring, laundry) or beauty (salons, parlours). Set at registration, never changed by the shop.';
create index partners_vertical_idx on public.partners (vertical, status);
comment on column public.partners.shop_kind is
  'Beauty shops: hair_salon or beauty_parlour (null for tailoring and laundry). Set at registration; the owner may switch between the two.';
-- Owner and manager may switch hair salon <-> beauty parlour (the check above
-- stops a tailor from becoming a salon). vertical itself stays out of the grant.
grant update (shop_kind) on table public.partners to authenticated;

-- ---------------------------------------------------------------- categories fit the shop
create function private.partner_categories_fit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.service_categories c join public.partners p on p.id = new.partner_id
    where c.id = new.category_id and c.vertical = p.vertical
  ) then
    raise exception 'this category does not fit this kind of shop' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke execute on function private.partner_categories_fit() from public, anon, authenticated;
create trigger partner_categories_fit before insert or update on public.partner_categories
for each row execute function private.partner_categories_fit();

-- ---------------------------------------------------------------- salon menu templates
alter table public.garment_types
  add column default_duration_min smallint check (default_duration_min between 5 and 480 and default_duration_min % 5 = 0),
  add column default_audience text check (default_audience in ('women', 'men', 'unisex'));
comment on column public.garment_types.default_duration_min is
  'Salon menu template: suggested length in minutes. The salon can change it.';
comment on column public.garment_types.default_audience is 'Salon menu template: suggested women / men / unisex.';

-- TODO(l10n-review): Odia/Hindi names are machine drafts.
insert into public.garment_types (category_id, slug, name, sort, default_duration_min, default_audience)
select c.id, v.slug, v.name::jsonb, v.sort, v.minutes, v.audience
from (values
  ('hair', 'female_haircut', '{"en": "Female haircut", "or": "ମହିଳା ହେୟାରକଟ୍", "hi": "महिला हेयरकट"}', 1, 45, 'women'),
  ('hair', 'male_haircut', '{"en": "Male haircut", "or": "ପୁରୁଷ ହେୟାରକଟ୍", "hi": "पुरुष हेयरकट"}', 2, 30, 'men'),
  ('hair', 'kids_haircut', '{"en": "Kids haircut", "or": "ପିଲାଙ୍କ ହେୟାରକଟ୍", "hi": "बच्चों का हेयरकट"}', 3, 30, 'unisex'),
  ('hair', 'hair_spa', '{"en": "Hair spa", "or": "ହେୟାର ସ୍ପା", "hi": "हेयर स्पा"}', 4, 60, 'unisex'),
  ('hair', 'hair_colour', '{"en": "Global hair colour", "or": "ପୂରା କେଶ ରଙ୍ଗ", "hi": "पूरे बालों में रंग"}', 5, 120, 'unisex'),
  ('hair', 'keratin', '{"en": "Keratin treatment", "or": "କେରାଟିନ୍ ଟ୍ରିଟମେଣ୍ଟ", "hi": "केराटिन ट्रीटमेंट"}', 6, 150, 'women'),
  ('hair', 'blow_dry', '{"en": "Blow-dry", "or": "ବ୍ଲୋ-ଡ୍ରାଏ", "hi": "ब्लो-ड्राई"}', 7, 30, 'women'),
  ('skin', 'clean_up', '{"en": "Clean-up", "or": "କ୍ଲିନ୍-ଅପ୍", "hi": "क्लीन-अप"}', 1, 30, 'unisex'),
  ('skin', 'facial', '{"en": "Facial", "or": "ଫେସିଆଲ୍", "hi": "फेशियल"}', 2, 60, 'unisex'),
  ('skin', 'threading', '{"en": "Eyebrow threading", "or": "ଆଖିଭୁଲତା ଥ୍ରେଡିଂ", "hi": "आइब्रो थ्रेडिंग"}', 3, 15, 'women'),
  ('skin', 'waxing_arms', '{"en": "Waxing, full arms", "or": "ୱାକ୍ସିଂ, ପୂରା ହାତ", "hi": "वैक्सिंग, पूरे हाथ"}', 4, 30, 'women'),
  ('skin', 'bleach', '{"en": "Face bleach", "or": "ମୁହଁ ବ୍ଲିଚ୍", "hi": "फेस ब्लीच"}', 5, 30, 'unisex'),
  ('spa', 'head_massage', '{"en": "Head massage", "or": "ମୁଣ୍ଡ ମାଲିସ୍", "hi": "सिर की मालिश"}', 1, 30, 'unisex'),
  ('spa', 'body_massage', '{"en": "Body massage", "or": "ଶରୀର ମାଲିସ୍", "hi": "बॉडी मसाज"}', 2, 60, 'unisex'),
  ('spa', 'foot_massage', '{"en": "Foot massage", "or": "ପାଦ ମାଲିସ୍", "hi": "पैरों की मालिश"}', 3, 30, 'unisex'),
  ('nails', 'manicure', '{"en": "Manicure", "or": "ମାନିକ୍ୟୁର୍", "hi": "मैनीक्योर"}', 1, 45, 'unisex'),
  ('nails', 'pedicure', '{"en": "Pedicure", "or": "ପେଡିକ୍ୟୁର୍", "hi": "पेडीक्योर"}', 2, 45, 'unisex'),
  ('nails', 'gel_polish', '{"en": "Gel nail polish", "or": "ଜେଲ୍ ନେଲ୍ ପଲିସ୍", "hi": "जेल नेल पॉलिश"}', 3, 45, 'women'),
  ('nails', 'nail_art', '{"en": "Nail art", "or": "ନେଲ୍ ଆର୍ଟ", "hi": "नेल आर्ट"}', 4, 60, 'women'),
  ('makeup', 'party_makeup', '{"en": "Party makeup", "or": "ପାର୍ଟି ମେକଅପ୍", "hi": "पार्टी मेकअप"}', 1, 60, 'women'),
  ('makeup', 'bridal_makeup', '{"en": "Bridal makeup", "or": "ବାହାଘର ମେକଅପ୍", "hi": "ब्राइडल मेकअप"}', 2, 180, 'women'),
  ('makeup', 'saree_draping', '{"en": "Saree draping", "or": "ଶାଢ଼ି ପିନ୍ଧାଇବା", "hi": "साड़ी ड्रेपिंग"}', 3, 30, 'women'),
  ('grooming', 'beard_trim', '{"en": "Beard trim", "or": "ଦାଢ଼ି ଟ୍ରିମ୍", "hi": "दाढ़ी ट्रिम"}', 1, 15, 'men'),
  ('grooming', 'shave', '{"en": "Shave", "or": "ସେଭ୍", "hi": "शेव"}', 2, 15, 'men'),
  ('grooming', 'haircut_beard', '{"en": "Haircut and beard", "or": "ହେୟାରକଟ୍ ଓ ଦାଢ଼ି", "hi": "हेयरकट और दाढ़ी"}', 3, 45, 'men'),
  ('grooming', 'men_hair_colour', '{"en": "Hair colour (men)", "or": "କେଶ ରଙ୍ଗ (ପୁରୁଷ)", "hi": "बालों में रंग (पुरुष)"}', 4, 45, 'men')
) as v(cat, slug, name, sort, minutes, audience)
join public.service_categories c on c.slug = v.cat;

-- ---------------------------------------------------------------- create_shop
drop function public.create_shop(text, integer, text, smallint[], text, numeric, numeric, text);
drop function private.create_shop(text, integer, text, smallint[], text, numeric, numeric, text);

-- p_shop_kind null = a tailoring / laundry shop (hidden in the app for now).
-- A salon must say who it serves (women, men or both).
create function private.create_shop(
  p_shop_name text, p_area_id integer, p_address text, p_category_ids smallint[],
  p_landmark text default null, p_lat numeric default null, p_lng numeric default null,
  p_phone_public text default null, p_shop_kind text default null, p_serves text[] default null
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
  v_vertical text := case when p_shop_kind is null then 'clothing' else 'beauty' end;
  v_serves text[] := coalesce(p_serves, '{}');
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
  if (p_lat is null) <> (p_lng is null) then
    raise exception 'give both latitude and longitude, or neither' using errcode = 'P0001';
  end if;
  if p_shop_kind is not null and p_shop_kind not in ('hair_salon', 'beauty_parlour') then
    raise exception 'unknown kind of shop' using errcode = 'P0001';
  end if;
  if p_shop_kind is not null and not (v_serves && array['women', 'men']) then
    raise exception 'choose who you serve' using errcode = 'P0001';
  end if;
  if not v_serves <@ array['women', 'men', 'kids'] then
    raise exception 'unknown customer group' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from unnest(p_category_ids) x(id)
    left join public.service_categories c on c.id = x.id and c.active and c.vertical = v_vertical
    where c.id is null
  ) then
    raise exception 'these services do not fit this kind of shop' using errcode = 'P0001';
  end if;

  -- Same registration sent twice (retry after a timeout): return the first.
  select p.id into v_id
  from public.partners p
  join public.partner_members m on m.partner_id = p.id and m.user_id = v_user and m.role = 'owner'
  where p.status = 'draft' and p.area_id = p_area_id
    and lower(btrim(p.shop_name)) = lower(btrim(p_shop_name))
    and p.created_at > now() - interval '10 minutes'
  limit 1;
  if v_id is not null then
    return v_id;
  end if;

  v_slug := trim(both '-' from regexp_replace(lower(p_shop_name), '[^a-z0-9]+', '-', 'g'));
  v_slug := case when v_slug = '' then 'shop' else left(v_slug, 50) end
            || '-' || substr(md5(gen_random_uuid()::text), 1, 5);

  insert into public.partners (slug, shop_name, city_id, area_id, address, landmark, lat, lng, phone_public,
                               vertical, shop_kind, serves)
  values (v_slug, btrim(p_shop_name), v_city, p_area_id, btrim(p_address), nullif(btrim(p_landmark), ''),
          round(p_lat, 6), round(p_lng, 6), p_phone_public,
          v_vertical, p_shop_kind, array(select distinct s from unnest(v_serves) s order by s))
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
revoke execute on function private.create_shop(text, integer, text, smallint[], text, numeric, numeric, text, text, text[])
  from public, anon;
grant execute on function private.create_shop(text, integer, text, smallint[], text, numeric, numeric, text, text, text[])
  to authenticated;

create function public.create_shop(
  p_shop_name text, p_area_id integer, p_address text, p_category_ids smallint[],
  p_landmark text default null, p_lat numeric default null, p_lng numeric default null,
  p_phone_public text default null, p_shop_kind text default null, p_serves text[] default null
)
returns uuid
language sql
security invoker
set search_path = ''
begin atomic
  select private.create_shop(p_shop_name, p_area_id, p_address, p_category_ids, p_landmark, p_lat, p_lng,
                             p_phone_public, p_shop_kind, p_serves);
end;
revoke execute on function public.create_shop(text, integer, text, smallint[], text, numeric, numeric, text, text, text[])
  from public, anon;
grant execute on function public.create_shop(text, integer, text, smallint[], text, numeric, numeric, text, text, text[])
  to authenticated;

-- ---------------------------------------------------------------- my_shops
drop function public.my_shops();
create function public.my_shops()
returns table (
  partner_id uuid, shop_name text, status public.partner_status, status_reason text,
  role public.member_role, employee_code text, joined_at timestamptz,
  can_edit_prices boolean, can_send_quotes boolean, can_see_customer_phone boolean,
  member_id uuid, shop_code text, vertical text, shop_kind text
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select p.id, p.shop_name, p.status, p.status_reason, m.role, m.employee_code, m.created_at,
         m.can_edit_prices, m.can_send_quotes, m.can_see_customer_phone, m.id, p.shop_code,
         p.vertical, p.shop_kind
  from public.partner_members m
  join public.partners p on p.id = m.partner_id
  where m.user_id = (select auth.uid()) and m.status = 'active' and p.status <> 'closed'
  order by m.created_at asc;
end;
revoke execute on function public.my_shops() from public, anon;
grant execute on function public.my_shops() to authenticated;

-- ---------------------------------------------------------------- admin_shops
drop function public.admin_shops(public.partner_status, text, integer);
drop function private.admin_shops(public.partner_status, text, integer);
create function private.admin_shops(p_status public.partner_status default null, p_query text default null, p_limit integer default 200)
returns table (
  partner_id uuid, shop_name text, shop_code text, status public.partner_status, status_reason text,
  area_name text, owner_name text, owner_phone text,
  gst_number text, udyam_number text, documents_pending integer, reports_open integer,
  submitted_at timestamptz, review_requested_at timestamptz, created_at timestamptz,
  vertical text, shop_kind text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_q text := nullif(btrim(coalesce(p_query, '')), '');
begin
  perform private.require_super_admin();
  return query
    select p.id, p.shop_name, p.shop_code, p.status, p.status_reason,
           a.name ->> 'en', pr.display_name, pr.phone,
           pp.gst_number, pp.udyam_number,
           (select count(*)::int from public.partner_documents d where d.partner_id = p.id and d.status = 'pending'),
           (select count(*)::int from public.shop_reports r where r.partner_id = p.id and r.status = 'open'),
           p.submitted_at, p.review_requested_at, p.created_at,
           p.vertical, p.shop_kind
    from public.partners p
    join public.areas a on a.id = p.area_id
    left join public.partner_private pp on pp.partner_id = p.id
    left join public.partner_members m on m.partner_id = p.id and m.role = 'owner' and m.status = 'active'
    left join public.profiles pr on pr.id = m.user_id
    where (p_status is null or p.status = p_status)
      and (v_q is null
           or p.shop_name ilike '%' || replace(replace(v_q, '%', '\%'), '_', '\_') || '%'
           or p.shop_code = upper(v_q)
           or pr.phone like '%' || regexp_replace(v_q, '\D', '', 'g') || '%' and length(regexp_replace(v_q, '\D', '', 'g')) >= 4)
    order by (p.status in ('submitted', 'under_review')) desc, p.submitted_at asc nulls last, p.created_at desc
    limit least(greatest(coalesce(p_limit, 200), 1), 500);
end;
$$;
revoke execute on function private.admin_shops(public.partner_status, text, integer) from public, anon;
grant execute on function private.admin_shops(public.partner_status, text, integer) to authenticated;

create function public.admin_shops(p_status public.partner_status default null, p_query text default null, p_limit integer default 200)
returns table (
  partner_id uuid, shop_name text, shop_code text, status public.partner_status, status_reason text,
  area_name text, owner_name text, owner_phone text,
  gst_number text, udyam_number text, documents_pending integer, reports_open integer,
  submitted_at timestamptz, review_requested_at timestamptz, created_at timestamptz,
  vertical text, shop_kind text
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select * from private.admin_shops(p_status, p_query, p_limit);
end;
revoke execute on function public.admin_shops(public.partner_status, text, integer) from public, anon;
grant execute on function public.admin_shops(public.partner_status, text, integer) to authenticated;
