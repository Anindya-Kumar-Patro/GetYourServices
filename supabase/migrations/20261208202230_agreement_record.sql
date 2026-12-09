-- Section 4, step 6: the partner agreement record.
-- SPEC §7 asks for the acceptance to be versioned, timestamped, with IP and
-- device. The app sends device facts (platform, app version, language: no
-- personal data); the database adds the caller's IP from the request (the
-- app can't see its own public IP). Only these keys are kept, each a short
-- string, so the record can't be stuffed with arbitrary data.
-- my_agreement(): what the owner needs to show the agreement screen.

create or replace function private.accept_agreement(p_partner uuid, p_version text, p_device_info jsonb default '{}')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_rate integer;
  v_headers jsonb := coalesce(nullif(current_setting('request.headers', true), '')::jsonb, '{}');
  v_ip text := btrim(split_part(coalesce(v_headers ->> 'x-forwarded-for', v_headers ->> 'x-real-ip', ''), ',', 1));
  v_info jsonb;
begin
  perform private.require_perm(p_partner, 'view_money');
  if coalesce(btrim(p_version), '') = '' or length(p_version) > 20 then
    raise exception 'agreement version required' using errcode = 'P0001';
  end if;
  v_rate := private.commission_rate_on(p_partner, (now() at time zone 'Asia/Kolkata')::date);
  select coalesce(jsonb_object_agg(key, left(value #>> '{}', 60)), '{}')
  into v_info
  from jsonb_each(case when jsonb_typeof(p_device_info) = 'object' then p_device_info else '{}' end)
  where key in ('platform', 'app', 'app_version', 'language', 'os', 'web')
    and jsonb_typeof(value) in ('string', 'number', 'boolean');
  if v_ip <> '' then
    v_info := v_info || jsonb_build_object('ip', left(v_ip, 45));
  end if;
  insert into public.partner_agreements (partner_id, version, rate_bps, accepted_by, device_info)
  values (p_partner, btrim(p_version), v_rate, v_user, v_info);
end;
$$;

-- The current rate, whether (re-)acceptance is needed, and the last acceptance.
create function private.my_agreement(p_partner uuid)
returns table (rate_bps integer, needed boolean, accepted_version text, accepted_at timestamptz, accepted_rate_bps integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_rate integer;
begin
  perform private.require_perm(p_partner, 'view_money');
  v_rate := private.commission_rate_on(p_partner, (now() at time zone 'Asia/Kolkata')::date);
  return query
    select v_rate,
           a.id is null or a.rate_bps < coalesce(v_rate, 0),
           a.version, a.accepted_at, a.rate_bps
    from (select 1) one
    left join lateral (
      select pa.id, pa.version, pa.accepted_at, pa.rate_bps from public.partner_agreements pa
      where pa.partner_id = p_partner order by pa.accepted_at desc, pa.id desc limit 1
    ) a on true;
end;
$$;
revoke execute on function private.my_agreement(uuid) from public, anon;
grant execute on function private.my_agreement(uuid) to authenticated;

create function public.my_agreement(p_partner uuid)
returns table (rate_bps integer, needed boolean, accepted_version text, accepted_at timestamptz, accepted_rate_bps integer)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select * from private.my_agreement(p_partner);
end;
revoke execute on function public.my_agreement(uuid) from public, anon;
grant execute on function public.my_agreement(uuid) to authenticated;
