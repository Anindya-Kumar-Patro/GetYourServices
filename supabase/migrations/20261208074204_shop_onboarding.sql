-- Section 4, step 1: shop onboarding.
--   partner_photos            front / inside / work photos (files in work-photos/<partner_id>/...)
--   my_shops()                shops I work at, with my role and the shop's status
--   onboarding_checklist()    what a shop still needs before it can be submitted
--   submit_shop()             now also needs a service or stock item, both shop photos,
--                             5 work photos, ID proof and shop proof (user, 2026-12-08)
--
-- The work-photos bucket is public (paths hold unguessable ids); the rows that
-- list the photos are public only while the shop is live.

-- ---------------------------------------------------------------- photos
create type public.photo_kind as enum ('front', 'inside', 'work');

create table public.partner_photos (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  kind public.photo_kind not null,
  storage_path text not null unique check (split_part(storage_path, '/', 1) = partner_id::text),
  garment_type_id smallint references public.garment_types (id),   -- "filter the gallery by garment"
  caption text check (length(btrim(caption)) between 1 and 140),
  sort smallint not null default 0 check (sort between 0 and 999),
  uploaded_by uuid default auth.uid() references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  check (kind = 'work' or garment_type_id is null)
);
comment on table public.partner_photos is
  'Shop photos: one front, one inside, up to 40 work photos. Files live in work-photos/<partner_id>/.';
create index partner_photos_partner_idx on public.partner_photos (partner_id, kind, sort);
create index partner_photos_garment_idx on public.partner_photos (garment_type_id);
create index partner_photos_uploaded_by_idx on public.partner_photos (uploaded_by);
-- One front and one inside photo; replace = delete then add.
create unique index partner_photos_one_front_inside_idx on public.partner_photos (partner_id, kind)
  where kind in ('front', 'inside');

-- At most 40 work photos per shop. Locks the shop row so two uploads at
-- once cannot both slip under the limit.
create function private.partner_photos_limit()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.kind = 'work' then
    perform 1 from public.partners where id = new.partner_id for update;
    if (select count(*) from public.partner_photos where partner_id = new.partner_id and kind = 'work') >= 40 then
      raise exception 'a shop can show at most 40 work photos' using errcode = 'P0001';
    end if;
  end if;
  return new;
end;
$$;
create trigger partner_photos_limit before insert on public.partner_photos
  for each row execute function private.partner_photos_limit();

alter table public.partner_photos enable row level security;
create policy "Anon reads live shop photos" on public.partner_photos for select to anon
  using ((select private.is_live_shop(partner_id)));
create policy "Shop photos visible like the shop" on public.partner_photos for select to authenticated
  using ((select private.is_live_shop(partner_id)) or (select private.has_shop_permission(partner_id, 'view_shop'))
         or (select private.is_admin()));
create policy "Owner and manager add photos" on public.partner_photos for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_profile')) and uploaded_by = (select auth.uid()));
create policy "Owner and manager arrange photos" on public.partner_photos for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_profile')))
  with check ((select private.has_shop_permission(partner_id, 'edit_profile')));
create policy "Owner and manager remove photos" on public.partner_photos for delete to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_profile')));
revoke all on table public.partner_photos from anon, authenticated;
grant select on table public.partner_photos to anon, authenticated;
grant insert (partner_id, kind, storage_path, garment_type_id, caption, sort, uploaded_by),
      update (garment_type_id, caption, sort),
      delete
  on table public.partner_photos to authenticated;

-- ---------------------------------------------------------------- my shops
-- The partner app's starting point: no rows = register or join a shop.
create function public.my_shops()
returns table (
  partner_id uuid, shop_name text, status public.partner_status, status_reason text,
  role public.member_role, employee_code text, joined_at timestamptz
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select p.id, p.shop_name, p.status, p.status_reason, m.role, m.employee_code, m.created_at
  from public.partner_members m
  join public.partners p on p.id = m.partner_id
  where m.user_id = (select auth.uid()) and m.status = 'active' and p.status <> 'closed'
  order by m.created_at asc;
end;
revoke execute on function public.my_shops() from public, anon;
grant execute on function public.my_shops() to authenticated;

-- ---------------------------------------------------------------- checklist
-- One row per thing a shop needs. Readable by anyone in the shop (documents
-- show only as done / not done). "required = false" items do not block submit.
create function private.onboarding_checklist(p_partner uuid)
returns table (item text, done boolean, required boolean, have integer, need integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_user();
  if not (private.has_shop_permission(p_partner, 'view_shop') or private.is_admin()) then
    raise exception 'not your shop' using errcode = '42501';
  end if;
  return query
  with c as (
    select
      (select p.lat is not null from public.partners p where p.id = p_partner) as located,
      (select count(*)::int from public.partner_hours where partner_id = p_partner) as hours,
      (select count(*)::int from public.services where partner_id = p_partner and active)
        + (select count(*)::int from public.catalogue_items where partner_id = p_partner and active) as offers,
      (select count(*)::int from public.partner_photos where partner_id = p_partner and kind = 'front') as front,
      (select count(*)::int from public.partner_photos where partner_id = p_partner and kind = 'inside') as inside,
      (select count(*)::int from public.partner_photos where partner_id = p_partner and kind = 'work') as work,
      (select count(*)::int from public.partner_documents
        where partner_id = p_partner and kind = 'id_proof' and status <> 'rejected') as id_proof,
      (select count(*)::int from public.partner_documents
        where partner_id = p_partner and kind = 'shop_proof' and status <> 'rejected') as shop_proof,
      (select count(*)::int from public.partner_agreements where partner_id = p_partner) as agreement
  )
  select x.item, x.have >= x.need, x.required, x.have, x.need
  from c, lateral (values
    (1, 'location', false, c.located::int, 1),
    (2, 'hours', true, least(c.hours, 1), 1),
    (3, 'services', true, least(c.offers, 1), 1),
    (4, 'front_photo', true, c.front, 1),
    (5, 'inside_photo', true, c.inside, 1),
    (6, 'work_photos', true, least(c.work, 5), 5),
    (7, 'id_proof', true, least(c.id_proof, 1), 1),
    (8, 'shop_proof', true, least(c.shop_proof, 1), 1),
    (9, 'agreement', true, least(c.agreement, 1), 1)
  ) as x(ord, item, required, have, need)
  order by x.ord;
end;
$$;
revoke execute on function private.onboarding_checklist(uuid) from public, anon;
grant execute on function private.onboarding_checklist(uuid) to authenticated;
create function public.onboarding_checklist(p_partner uuid)
returns table (item text, done boolean, required boolean, have integer, need integer)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select * from private.onboarding_checklist(p_partner);
end;
revoke execute on function public.onboarding_checklist(uuid) from public, anon;
grant execute on function public.onboarding_checklist(uuid) to authenticated;

-- ---------------------------------------------------------------- submit
-- Same checks as before (owner only, draft or rejected) plus every required
-- checklist item. The error names the first missing item for the app.
create or replace function private.submit_shop(p_partner uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_missing text;
begin
  perform private.require_user();
  perform private.require_perm(p_partner, 'manage_documents');
  if not exists (select 1 from public.partners where id = p_partner and status in ('draft', 'rejected')) then
    raise exception 'only a draft or rejected shop can be submitted' using errcode = 'P0001';
  end if;
  select item into v_missing from private.onboarding_checklist(p_partner) where required and not done limit 1;
  if v_missing is not null then
    raise exception 'not ready to submit: %', v_missing using errcode = 'P0001';
  end if;
  update public.partners set status = 'submitted', submitted_at = now(), status_reason = null
  where id = p_partner;
end;
$$;
