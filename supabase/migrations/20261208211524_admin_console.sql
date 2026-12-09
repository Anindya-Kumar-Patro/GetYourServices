-- Section 4, step 8: the admin website's data (user, 2026-12-09: one admin
-- website; only the user as super admin for now; admins can change anything,
-- each change with a reason, audited).
--   admin_dashboard()                 counts for the home page
--   admin_shops(status, query)        shop list: owner, GST/Udyam, pending documents, open reports
--   admin_people(kind, query)         customers or shop people, with their shops
--   admin_shop_staff(shop)            a shop's staff (with phones, for support)
--   admin_update_shop / admin_update_shop_private / admin_update_profile
--   admin_set_member / admin_resolve_report
-- Reads that RLS already gives admins (partners, documents, photos, prices,
-- hours, agreements, reports, audit log) stay plain table reads.
-- Every function: super admin in an MFA (aal2) session, else 42501.

-- ---------------------------------------------------------------- reads
create function private.admin_dashboard()
returns table (
  shops_waiting integer, shops_draft integer, shops_live integer, shops_suspended integer, shops_rejected integer,
  review_requests integer, documents_pending integer, reports_open integer,
  customers integer, shop_people integer, new_people_7d integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  return query select
    (select count(*)::int from public.partners where status in ('submitted', 'under_review')),
    (select count(*)::int from public.partners where status = 'draft'),
    (select count(*)::int from public.partners where status = 'live'),
    (select count(*)::int from public.partners where status = 'suspended'),
    (select count(*)::int from public.partners where status = 'rejected'),
    (select count(*)::int from public.partners where status = 'live' and review_requested_at is not null),
    (select count(*)::int from public.partner_documents where status = 'pending'),
    (select count(*)::int from public.shop_reports where status = 'open'),
    (select count(*)::int from public.profiles p
       where not exists (select 1 from public.partner_members m where m.user_id = p.id)
         and not exists (select 1 from public.platform_admins a where a.user_id = p.id)),
    (select count(distinct user_id)::int from public.partner_members where status <> 'removed'),
    (select count(*)::int from public.profiles where created_at > now() - interval '7 days');
end;
$$;

create function private.admin_shops(p_status public.partner_status default null, p_query text default null, p_limit integer default 200)
returns table (
  partner_id uuid, shop_name text, shop_code text, status public.partner_status, status_reason text,
  area_name text, owner_name text, owner_phone text,
  gst_number text, udyam_number text, documents_pending integer, reports_open integer,
  submitted_at timestamptz, review_requested_at timestamptz, created_at timestamptz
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
           p.submitted_at, p.review_requested_at, p.created_at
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

-- p_kind: 'customers' (no shop) or 'shop' (anyone who works or worked at a shop).
create function private.admin_people(p_kind text, p_query text default null, p_limit integer default 200)
returns table (
  user_id uuid, display_name text, phone text, area_name text, language text,
  created_at timestamptz, orders integer, shops jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_q text := nullif(btrim(coalesce(p_query, '')), '');
  v_digits text := regexp_replace(coalesce(p_query, ''), '\D', '', 'g');
begin
  perform private.require_super_admin();
  if p_kind not in ('customers', 'shop') then
    raise exception 'kind is customers or shop' using errcode = 'P0001';
  end if;
  return query
    select pr.id, pr.display_name, pr.phone, a.name ->> 'en', pr.language, pr.created_at,
           (select count(*)::int from public.orders o where o.customer_id = pr.id),
           coalesce((
             select jsonb_agg(jsonb_build_object(
                      'partner_id', m.partner_id, 'shop_name', p.shop_name, 'member_id', m.id,
                      'role', m.role, 'employee_code', m.employee_code, 'status', m.status,
                      'name', m.display_name)
                    order by m.created_at)
             from public.partner_members m join public.partners p on p.id = m.partner_id
             where m.user_id = pr.id), '[]'::jsonb)
    from public.profiles pr
    left join public.areas a on a.id = pr.area_id
    where not exists (select 1 from public.platform_admins pa where pa.user_id = pr.id)
      and (case when p_kind = 'customers'
                then not exists (select 1 from public.partner_members m where m.user_id = pr.id)
                else exists (select 1 from public.partner_members m where m.user_id = pr.id) end)
      and (v_q is null
           or pr.display_name ilike '%' || replace(replace(v_q, '%', '\%'), '_', '\_') || '%'
           or (length(v_digits) >= 4 and pr.phone like '%' || v_digits || '%')
           or exists (select 1 from public.partner_members m where m.user_id = pr.id and m.employee_code = upper(v_q)))
    order by pr.created_at desc
    limit least(greatest(coalesce(p_limit, 200), 1), 500);
end;
$$;

create function private.admin_shop_staff(p_partner uuid)
returns table (
  member_id uuid, user_id uuid, display_name text, phone text, employee_code text,
  role public.member_role, status public.member_status,
  can_edit_prices boolean, can_send_quotes boolean, can_see_customer_phone boolean,
  joined_at timestamptz, has_password boolean, id_last4 text, id_path text, id_delete_after timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_super_admin();
  return query
    select m.id, m.user_id, coalesce(m.display_name, p.display_name), p.phone, m.employee_code, m.role, m.status,
           m.can_edit_prices, m.can_send_quotes, m.can_see_customer_phone, m.created_at,
           coalesce(u.encrypted_password, '') <> '', e.last4, e.storage_path, e.delete_after
    from public.partner_members m
    left join public.profiles p on p.id = m.user_id
    left join auth.users u on u.id = m.user_id
    left join public.employee_ids e on e.member_id = m.id
    where m.partner_id = p_partner
    order by m.employee_code;
end;
$$;

-- ---------------------------------------------------------------- changes
-- A reason of at least 2 characters, or 22023.
create function private.require_reason(p_reason text)
returns void
language plpgsql
immutable
security invoker
set search_path = ''
as $$
begin
  if length(btrim(coalesce(p_reason, ''))) < 2 then
    raise exception 'a reason is required' using errcode = '22023';
  end if;
end;
$$;
revoke execute on function private.require_reason(text) from public, anon, authenticated;

-- Admin edits to a shop's public details. Keys not listed are refused.
-- Status, verification and metrics keep their own admin functions.
create function private.admin_update_shop(p_partner uuid, p_changes jsonb, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_allowed constant text[] := array['shop_name', 'description', 'address', 'landmark', 'area_id', 'phone_public',
                                     'languages', 'serves', 'accepting_requests', 'lat', 'lng'];
  v_bad text;
  v_before jsonb;
  v_after jsonb;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_reason);
  if jsonb_typeof(p_changes) <> 'object' or p_changes = '{}' then
    raise exception 'nothing to change' using errcode = '22023';
  end if;
  select k into v_bad from jsonb_object_keys(p_changes) k where k <> all (v_allowed) limit 1;
  if v_bad is not null then
    raise exception 'admin cannot change % here', v_bad using errcode = '22023';
  end if;
  select to_jsonb(p) into v_before from public.partners p where id = p_partner for update;
  if v_before is null then
    raise exception 'unknown shop' using errcode = 'P0001';
  end if;
  update public.partners p set
    shop_name = case when p_changes ? 'shop_name' then btrim(p_changes ->> 'shop_name') else p.shop_name end,
    description = case when p_changes ? 'description' then nullif(btrim(p_changes ->> 'description'), '') else p.description end,
    address = case when p_changes ? 'address' then btrim(p_changes ->> 'address') else p.address end,
    landmark = case when p_changes ? 'landmark' then nullif(btrim(p_changes ->> 'landmark'), '') else p.landmark end,
    area_id = case when p_changes ? 'area_id' then (p_changes ->> 'area_id')::int else p.area_id end,
    phone_public = case when p_changes ? 'phone_public' then nullif(p_changes ->> 'phone_public', '') else p.phone_public end,
    languages = case when p_changes ? 'languages' then array(select jsonb_array_elements_text(p_changes -> 'languages')) else p.languages end,
    serves = case when p_changes ? 'serves' then array(select jsonb_array_elements_text(p_changes -> 'serves')) else p.serves end,
    accepting_requests = case when p_changes ? 'accepting_requests' then (p_changes ->> 'accepting_requests')::boolean else p.accepting_requests end,
    lat = case when p_changes ? 'lat' then round((p_changes ->> 'lat')::numeric, 6) else p.lat end,
    lng = case when p_changes ? 'lng' then round((p_changes ->> 'lng')::numeric, 6) else p.lng end
  where p.id = p_partner;
  select to_jsonb(p) into v_after from public.partners p where id = p_partner;
  perform private.audit('admin_update_shop', 'partners', p_partner::text,
    (select jsonb_object_agg(k, v_before -> k) from jsonb_object_keys(p_changes) k),
    (select jsonb_object_agg(k, v_after -> k) from jsonb_object_keys(p_changes) k),
    btrim(p_reason));
end;
$$;

-- GST, Udyam and UPI. Empty string clears.
create function private.admin_update_shop_private(p_partner uuid, p_changes jsonb, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_bad text;
  v_before jsonb;
  v_after jsonb;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_reason);
  select k into v_bad from jsonb_object_keys(coalesce(p_changes, '{}')) k
  where k <> all (array['gst_number', 'udyam_number', 'upi_id']) limit 1;
  if v_bad is not null or coalesce(p_changes, '{}') = '{}' then
    raise exception 'admin cannot change % here', coalesce(v_bad, 'nothing') using errcode = '22023';
  end if;
  insert into public.partner_private (partner_id) values (p_partner) on conflict do nothing;
  select to_jsonb(pp) into v_before from public.partner_private pp where partner_id = p_partner for update;
  update public.partner_private pp set
    gst_number = case when p_changes ? 'gst_number' then nullif(upper(btrim(p_changes ->> 'gst_number')), '') else pp.gst_number end,
    udyam_number = case when p_changes ? 'udyam_number' then nullif(upper(btrim(p_changes ->> 'udyam_number')), '') else pp.udyam_number end,
    upi_id = case when p_changes ? 'upi_id' then nullif(btrim(p_changes ->> 'upi_id'), '') else pp.upi_id end
  where pp.partner_id = p_partner;
  select to_jsonb(pp) into v_after from public.partner_private pp where partner_id = p_partner;
  perform private.audit('admin_update_shop_private', 'partner_private', p_partner::text,
    (select jsonb_object_agg(k, v_before -> k) from jsonb_object_keys(p_changes) k),
    (select jsonb_object_agg(k, v_after -> k) from jsonb_object_keys(p_changes) k),
    btrim(p_reason));
end;
$$;

-- Name, area and language of anyone. The phone is not editable here (it is
-- the sign-in; a change goes through Auth with a code).
create function private.admin_update_profile(p_user uuid, p_changes jsonb, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_bad text;
  v_before jsonb;
  v_after jsonb;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_reason);
  select k into v_bad from jsonb_object_keys(coalesce(p_changes, '{}')) k
  where k <> all (array['display_name', 'area_id', 'language']) limit 1;
  if v_bad is not null or coalesce(p_changes, '{}') = '{}' then
    raise exception 'admin cannot change % here', coalesce(v_bad, 'nothing') using errcode = '22023';
  end if;
  select to_jsonb(p) into v_before from public.profiles p where id = p_user for update;
  if v_before is null then
    raise exception 'unknown person' using errcode = 'P0001';
  end if;
  update public.profiles p set
    display_name = case when p_changes ? 'display_name' then nullif(btrim(p_changes ->> 'display_name'), '') else p.display_name end,
    area_id = case when p_changes ? 'area_id' then (p_changes ->> 'area_id')::int else p.area_id end,
    language = case when p_changes ? 'language' then p_changes ->> 'language' else p.language end
  where p.id = p_user;
  select to_jsonb(p) into v_after from public.profiles p where id = p_user;
  perform private.audit('admin_update_profile', 'profiles', p_user::text,
    (select jsonb_object_agg(k, v_before -> k) from jsonb_object_keys(p_changes) k),
    (select jsonb_object_agg(k, v_after -> k) from jsonb_object_keys(p_changes) k),
    btrim(p_reason));
end;
$$;

-- Role, status, switches and name of a shop member. Ownership has its own
-- function (admin_transfer_ownership).
create function private.admin_set_member(
  p_member uuid, p_role public.member_role, p_status public.member_status,
  p_can_edit_prices boolean, p_can_send_quotes boolean, p_can_see_customer_phone boolean,
  p_name text, p_reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  m public.partner_members%rowtype;
  v_after jsonb;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_reason);
  select * into m from public.partner_members where id = p_member for update;
  if m.id is null then
    raise exception 'unknown member' using errcode = 'P0001';
  end if;
  if m.role = 'owner' or p_role = 'owner' then
    raise exception 'ownership changes through admin_transfer_ownership' using errcode = 'P0001';
  end if;
  if p_can_edit_prices and p_role <> 'manager' then
    raise exception 'only a manager can be allowed to change prices' using errcode = 'P0001';
  end if;
  update public.partner_members set
    role = p_role, status = p_status, can_edit_prices = p_can_edit_prices, can_send_quotes = p_can_send_quotes,
    can_see_customer_phone = p_can_see_customer_phone,
    display_name = coalesce(nullif(btrim(p_name), ''), display_name)
  where id = p_member;
  select to_jsonb(x) - 'updated_at' into v_after from public.partner_members x where id = p_member;
  perform private.audit('admin_set_member', 'partner_members', p_member::text,
    to_jsonb(m) - 'updated_at', v_after, btrim(p_reason));
end;
$$;

create function private.admin_resolve_report(p_report uuid, p_status text, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.shop_reports%rowtype;
begin
  perform private.require_super_admin();
  perform private.require_reason(p_note);
  if p_status not in ('actioned', 'dismissed', 'open') then
    raise exception 'status is actioned, dismissed or open' using errcode = '22023';
  end if;
  select * into r from public.shop_reports where id = p_report for update;
  if r.id is null then
    raise exception 'unknown report' using errcode = 'P0001';
  end if;
  update public.shop_reports set
    status = p_status,
    resolution_note = case when p_status = 'open' then null else left(btrim(p_note), 500) end,
    reviewed_by = case when p_status = 'open' then null else (select auth.uid()) end,
    reviewed_at = case when p_status = 'open' then null else now() end
  where id = p_report;
  perform private.audit('admin_resolve_report', 'shop_reports', p_report::text,
    jsonb_build_object('status', r.status), jsonb_build_object('status', p_status), btrim(p_note));
end;
$$;

-- ---------------------------------------------------------------- API wrappers
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname as name,
           pg_get_function_arguments(p.oid) as args, pg_get_function_result(p.oid) as result,
           pg_get_function_identity_arguments(p.oid) as ident
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private'
      and p.proname in ('admin_dashboard', 'admin_shops', 'admin_people', 'admin_shop_staff', 'admin_update_shop',
                        'admin_update_shop_private', 'admin_update_profile', 'admin_set_member', 'admin_resolve_report')
  loop
    execute format('revoke execute on function %s from public, anon', f.sig);
    execute format('grant execute on function %s to authenticated', f.sig);
    execute format(
      'create function public.%I(%s) returns %s language sql %s security invoker set search_path = %L begin atomic %s; end',
      f.name, f.args, f.result,
      case when f.result like 'TABLE%' or f.name in ('admin_dashboard') then 'stable' else 'volatile' end,
      '',
      case when f.result like 'TABLE%'
           then format('select * from private.%I(%s)', f.name,
                  (select string_agg(split_part(btrim(a), ' ', 1), ', ')
                   from unnest(string_to_array(f.ident, ',')) a where btrim(a) <> ''))
           else format('select private.%I(%s)', f.name,
                  (select string_agg(split_part(btrim(a), ' ', 1), ', ')
                   from unnest(string_to_array(f.ident, ',')) a where btrim(a) <> ''))
      end);
    execute format('revoke execute on function public.%I(%s) from public, anon', f.name, f.ident);
    execute format('grant execute on function public.%I(%s) to authenticated', f.name, f.ident);
  end loop;
end;
$$;
