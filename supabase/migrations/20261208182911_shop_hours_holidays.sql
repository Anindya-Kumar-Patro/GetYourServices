-- Section 4, step 4: shop details, weekly hours, holidays and leave.
-- Details (about, languages, who you make for, home measurement, pickup,
-- express) are plain column updates under the existing RLS + column grants.
-- Hours: the app saves the whole week in one call, so a half-saved week
-- (some days deleted, others not yet inserted) can't happen.
-- Holidays: added through a checked call (not in the past, at most 90 days,
-- no overlap with another holiday); removed with a plain delete (RLS).

-- ---------------------------------------------------------------- hours
-- p_hours: [{"weekday": 1-7, "opens": "HH:MM", "closes": "HH:MM"}, ...]
-- Up to 3 opening times a day (morning, after lunch, evening). An empty list
-- clears the week. Returns how many rows were saved.
create function private.set_shop_hours(p_partner uuid, p_hours jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  perform private.require_perm(p_partner, 'edit_hours');
  if p_hours is null or jsonb_typeof(p_hours) <> 'array' then
    raise exception 'hours must be a list' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_hours) e
    where jsonb_typeof(e) <> 'object'
       or not (e ? 'weekday' and e ? 'opens' and e ? 'closes')
  ) then
    raise exception 'each opening time needs weekday, opens and closes' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_hours) e
    group by e->>'weekday' having count(*) > 3
  ) then
    raise exception 'at most 3 opening times a day' using errcode = 'P0001';
  end if;

  delete from public.partner_hours where partner_id = p_partner;
  begin
    insert into public.partner_hours (partner_id, weekday, opens, closes)
    select p_partner, (e->>'weekday')::smallint, (e->>'opens')::time, (e->>'closes')::time
    from jsonb_array_elements(p_hours) e;
  exception
    when exclusion_violation then
      raise exception 'opening times overlap' using errcode = 'P0001';
    when check_violation then
      raise exception 'each opening time must close after it opens, on days 1 to 7' using errcode = 'P0001';
  end;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
revoke execute on function private.set_shop_hours(uuid, jsonb) from public, anon;
grant execute on function private.set_shop_hours(uuid, jsonb) to authenticated;

create function public.set_shop_hours(p_partner uuid, p_hours jsonb)
returns integer
language sql
security invoker
set search_path = ''
begin atomic
  select private.set_shop_hours(p_partner, p_hours);
end;
revoke execute on function public.set_shop_hours(uuid, jsonb) from public, anon;
grant execute on function public.set_shop_hours(uuid, jsonb) to authenticated;

-- ---------------------------------------------------------------- holidays
-- A closed day or a stretch of leave. From today (IST) onwards, at most 90
-- days long, not overlapping another one. Returns the new row's id.
create function private.add_shop_holiday(p_partner uuid, p_from date, p_to date, p_note text default null)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_id bigint;
begin
  perform private.require_perm(p_partner, 'edit_hours');
  if p_from is null or p_to is null or p_to < p_from then
    raise exception 'the leave must end on or after the day it starts' using errcode = 'P0001';
  end if;
  if p_from < v_today then
    raise exception 'the leave cannot start in the past' using errcode = 'P0001';
  end if;
  if p_to - p_from + 1 > 90 then
    raise exception 'the leave can be at most 90 days' using errcode = 'P0001';
  end if;
  if length(btrim(coalesce(p_note, ''))) > 120 then
    raise exception 'the note can be at most 120 characters' using errcode = 'P0001';
  end if;
  -- Lock the shop row so two adds at once can't both pass the overlap check.
  perform 1 from public.partners where id = p_partner for update;
  if exists (
    select 1 from public.partner_holidays
    where partner_id = p_partner and from_date <= p_to and to_date >= p_from
  ) then
    raise exception 'these days overlap another holiday' using errcode = 'P0001';
  end if;
  insert into public.partner_holidays (partner_id, from_date, to_date, note)
  values (p_partner, p_from, p_to, nullif(btrim(p_note), ''))
  returning id into v_id;
  return v_id;
end;
$$;
revoke execute on function private.add_shop_holiday(uuid, date, date, text) from public, anon;
grant execute on function private.add_shop_holiday(uuid, date, date, text) to authenticated;

create function public.add_shop_holiday(p_partner uuid, p_from date, p_to date, p_note text default null)
returns bigint
language sql
security invoker
set search_path = ''
begin atomic
  select private.add_shop_holiday(p_partner, p_from, p_to, p_note);
end;
revoke execute on function public.add_shop_holiday(uuid, date, date, text) from public, anon;
grant execute on function public.add_shop_holiday(uuid, date, date, text) to authenticated;
