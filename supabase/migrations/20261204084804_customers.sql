-- Customers' family and measurements (Section 2, step 5).
--   family_members, measurement_sets (versioned, validated against the
--   template, stored in mm), measurement_shares (per family member per shop,
--   revocable at any time: the DPDP consent for measurements).
-- Measurements are PII: never in logs, notifications or analytics. Admins
-- have no read access; support access is a later, explicit decision.

create table public.family_members (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users (id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 60),
  relation text not null check (relation in ('self', 'spouse', 'child', 'parent', 'sibling', 'other')),
  gender text check (gender in ('female', 'male', 'other')),
  age_band text check (age_band in ('child', 'teen', 'adult', 'senior')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index family_members_customer_idx on public.family_members (customer_id);
create unique index family_members_one_self_idx on public.family_members (customer_id) where relation = 'self';
create trigger family_members_touch before update on public.family_members
for each row execute function private.touch_updated_at();

-- Never updated: a change is a new version that supersedes the old one.
create table public.measurement_sets (
  id uuid primary key default gen_random_uuid(),
  family_member_id uuid not null references public.family_members (id) on delete cascade,
  template_id smallint not null references public.measurement_templates (id),
  "values" jsonb not null check (jsonb_typeof("values") = 'object'),   -- {"bust": 860, ...} in mm
  display_unit text not null default 'in' check (display_unit in ('in', 'cm')),
  notes text check (length(notes) <= 500),
  version integer not null default 1,
  supersedes_id uuid references public.measurement_sets (id) on delete set null,
  measured_by_partner_id uuid references public.partners (id) on delete set null,
  created_by uuid default auth.uid() references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);
create index measurement_sets_member_idx on public.measurement_sets (family_member_id, template_id, version desc);
create index measurement_sets_supersedes_idx on public.measurement_sets (supersedes_id);
create index measurement_sets_template_idx on public.measurement_sets (template_id);
create index measurement_sets_partner_idx on public.measurement_sets (measured_by_partner_id);
create index measurement_sets_created_by_idx on public.measurement_sets (created_by);
create unique index measurement_sets_one_successor_idx on public.measurement_sets (supersedes_id) where supersedes_id is not null;

create table public.measurement_shares (
  id uuid primary key default gen_random_uuid(),
  family_member_id uuid not null references public.family_members (id) on delete cascade,
  partner_id uuid not null references public.partners (id) on delete cascade,
  granted_at timestamptz not null default now(),
  revoked_at timestamptz,
  check (revoked_at is null or revoked_at >= granted_at)
);
create unique index measurement_shares_active_idx on public.measurement_shares (family_member_id, partner_id) where revoked_at is null;
create index measurement_shares_partner_idx on public.measurement_shares (partner_id) where revoked_at is null;

-- ---------------------------------------------------------------- helpers
create function private.owns_family_member(p_member uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.family_members
                 where id = p_member and customer_id = (select auth.uid()));
$$;

-- True when the caller works at a shop the customer shared this person with,
-- with the given permission (view_orders to read, update_orders to add).
create function private.shared_with_my_shop(p_member uuid, p_perm text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.measurement_shares s
                 where s.family_member_id = p_member and s.revoked_at is null
                   and private.has_shop_permission(s.partner_id, p_perm));
$$;
revoke execute on function private.owns_family_member(uuid), private.shared_with_my_shop(uuid, text) from public;
grant execute on function private.owns_family_member(uuid), private.shared_with_my_shop(uuid, text) to authenticated;

-- Values must match the template: known keys, numbers in mm within range,
-- every required field present. Version and lineage are set here.
create function private.measurement_sets_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  t_fields jsonb;
  prev public.measurement_sets%rowtype;
  bad text;
begin
  select fields into t_fields from public.measurement_templates where id = new.template_id;
  select k into bad from jsonb_object_keys(new."values") k
  where not exists (select 1 from jsonb_array_elements(t_fields) f where f ->> 'key' = k) limit 1;
  if bad is not null then
    raise exception 'unknown measurement %', bad using errcode = '23514';
  end if;
  select f ->> 'key' into bad from jsonb_array_elements(t_fields) f
  where (f ->> 'required')::boolean and not (new."values" ? (f ->> 'key')) limit 1;
  if bad is not null then
    raise exception 'missing measurement %', bad using errcode = '23514';
  end if;
  select f ->> 'key' into bad from jsonb_array_elements(t_fields) f
  where new."values" ? (f ->> 'key')
    and (jsonb_typeof(new."values" -> (f ->> 'key')) <> 'number'
         or (new."values" ->> (f ->> 'key'))::numeric <> trunc((new."values" ->> (f ->> 'key'))::numeric)
         or (new."values" ->> (f ->> 'key'))::numeric not between (f ->> 'min_mm')::numeric and (f ->> 'max_mm')::numeric)
  limit 1;
  if bad is not null then
    raise exception 'measurement % is out of range', bad using errcode = '23514';
  end if;

  if new.supersedes_id is not null then
    select * into prev from public.measurement_sets where id = new.supersedes_id;
    if prev.family_member_id is distinct from new.family_member_id or prev.template_id <> new.template_id then
      raise exception 'a new version must be for the same person and garment' using errcode = '23514';
    end if;
    new.version := prev.version + 1;
  else
    new.version := 1;
  end if;
  return new;
end;
$$;
revoke execute on function private.measurement_sets_validate() from public, anon, authenticated;
create trigger measurement_sets_validate before insert on public.measurement_sets
for each row execute function private.measurement_sets_validate();

-- ---------------------------------------------------------------- RLS
alter table public.family_members enable row level security;
alter table public.measurement_sets enable row level security;
alter table public.measurement_shares enable row level security;

create policy "Customers manage their family; shared shops read" on public.family_members for select to authenticated
  using (customer_id = (select auth.uid()) or (select private.shared_with_my_shop(id, 'view_orders')));
create policy "Customers add family members" on public.family_members for insert to authenticated
  with check (customer_id = (select auth.uid()));
create policy "Customers edit family members" on public.family_members for update to authenticated
  using (customer_id = (select auth.uid())) with check (customer_id = (select auth.uid()));
create policy "Customers remove family members" on public.family_members for delete to authenticated
  using (customer_id = (select auth.uid()));
revoke all on table public.family_members from anon, authenticated;
grant select, delete on table public.family_members to authenticated;
grant insert (customer_id, name, relation, gender, age_band), update (name, relation, gender, age_band)
  on table public.family_members to authenticated;

create policy "Measurements: own family or shared shops" on public.measurement_sets for select to authenticated
  using ((select private.owns_family_member(family_member_id))
         or (select private.shared_with_my_shop(family_member_id, 'view_orders')));
create policy "Customers and shared shops add measurement versions" on public.measurement_sets for insert to authenticated
  with check (
    ((select private.owns_family_member(family_member_id)) and measured_by_partner_id is null)
    or ((select private.shared_with_my_shop(family_member_id, 'update_orders'))
        and measured_by_partner_id is not null
        and (select private.has_shop_permission(measured_by_partner_id, 'update_orders'))
        and exists (select 1 from public.measurement_shares s
                    where s.family_member_id = measurement_sets.family_member_id
                      and s.partner_id = measured_by_partner_id and s.revoked_at is null))
  );
create policy "Customers delete their measurements" on public.measurement_sets for delete to authenticated
  using ((select private.owns_family_member(family_member_id)));
revoke all on table public.measurement_sets from anon, authenticated;
grant select, delete on table public.measurement_sets to authenticated;
grant insert (family_member_id, template_id, "values", display_unit, notes, supersedes_id, measured_by_partner_id)
  on table public.measurement_sets to authenticated;

create policy "Customers see their shares; shops see shares to them" on public.measurement_shares for select to authenticated
  using ((select private.owns_family_member(family_member_id))
         or (select private.has_shop_permission(partner_id, 'view_orders')));
create policy "Customers share measurements" on public.measurement_shares for insert to authenticated
  with check ((select private.owns_family_member(family_member_id)) and revoked_at is null);
create policy "Customers revoke shares" on public.measurement_shares for update to authenticated
  using ((select private.owns_family_member(family_member_id)))
  with check ((select private.owns_family_member(family_member_id)) and revoked_at is not null);
revoke all on table public.measurement_shares from anon, authenticated;
grant select on table public.measurement_shares to authenticated;
grant insert (family_member_id, partner_id), update (revoked_at) on table public.measurement_shares to authenticated;
