-- Section 4, step 3: register a shop in one call.
-- create_shop now also takes the landmark, the shop's spot ("I'm at the shop")
-- and its public phone, so a dropped connection can't leave half a shop.
-- A retry of the same registration within 10 minutes (same owner, name and
-- area) returns the shop already made instead of a duplicate.

drop function public.create_shop(text, integer, text, smallint[]);
drop function private.create_shop(text, integer, text, smallint[]);

create function private.create_shop(
  p_shop_name text, p_area_id integer, p_address text, p_category_ids smallint[],
  p_landmark text default null, p_lat numeric default null, p_lng numeric default null,
  p_phone_public text default null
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
  if (p_lat is null) <> (p_lng is null) then
    raise exception 'give both latitude and longitude, or neither' using errcode = 'P0001';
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

  insert into public.partners (slug, shop_name, city_id, area_id, address, landmark, lat, lng, phone_public)
  values (v_slug, btrim(p_shop_name), v_city, p_area_id, btrim(p_address), nullif(btrim(p_landmark), ''),
          round(p_lat, 6), round(p_lng, 6), p_phone_public)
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
revoke execute on function private.create_shop(text, integer, text, smallint[], text, numeric, numeric, text) from public, anon;
grant execute on function private.create_shop(text, integer, text, smallint[], text, numeric, numeric, text) to authenticated;

create function public.create_shop(
  p_shop_name text, p_area_id integer, p_address text, p_category_ids smallint[],
  p_landmark text default null, p_lat numeric default null, p_lng numeric default null,
  p_phone_public text default null
)
returns uuid
language sql
security invoker
set search_path = ''
begin atomic
  select private.create_shop(p_shop_name, p_area_id, p_address, p_category_ids, p_landmark, p_lat, p_lng, p_phone_public);
end;
revoke execute on function public.create_shop(text, integer, text, smallint[], text, numeric, numeric, text) from public, anon;
grant execute on function public.create_shop(text, integer, text, smallint[], text, numeric, numeric, text) to authenticated;
