-- Section 4, step 7: staff management (user request, 2026-12-08).
--   partners.shop_code        short code staff type to sign in with a password
--   names                     the owner's name for each employee (invite → member)
--   employee_ids              masked Aadhaar copy + last 4 digits, consent, deleted
--                             90 days after the employee is removed
--   shop_staff / shop_invites the owner's staff list (no phone numbers)
--   create_invite             + the employee's name
--   set_member_name, save_employee_id, remove_employee_id
--   my_shops                  + my member id and the shop code
--   staff_login_check         for the staff-sign-in Edge Function only (service role):
--                             rate limit + shop code / EMP ID → phone, never returned to users
-- Every change is checked here; the app only hides what a person can't do.

-- ---------------------------------------------------------------- shop code
create function private.new_shop_code()
returns text
language plpgsql
volatile
security invoker
set search_path = ''
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';   -- no 0/O, 1/I/L
  v_code text;
begin
  loop
    v_code := '';
    for i in 1..6 loop
      v_code := v_code || substr(v_alphabet, 1 + (get_byte(extensions.gen_random_bytes(1), 0) % length(v_alphabet)), 1);
    end loop;
    exit when not exists (select 1 from public.partners where shop_code = v_code);
  end loop;
  return v_code;
end;
$$;
revoke execute on function private.new_shop_code() from public, anon, authenticated;

alter table public.partners add column shop_code text;
update public.partners set shop_code = private.new_shop_code() where shop_code is null;
alter table public.partners
  alter column shop_code set default private.new_shop_code(),
  alter column shop_code set not null,
  add constraint partners_shop_code_key unique (shop_code),
  add constraint partners_shop_code_check check (shop_code ~ '^[A-HJ-NP-Z2-9]{6}$');
-- Not in the shop's update grant: the code never changes.

-- ---------------------------------------------------------------- names
alter table public.partner_invites add column display_name text
  check (length(btrim(display_name)) between 2 and 60);
alter table public.partner_members add column display_name text
  check (length(btrim(display_name)) between 2 and 60);

-- ---------------------------------------------------------------- employee ids
create table public.employee_ids (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  member_id uuid not null unique references public.partner_members (id) on delete cascade,
  storage_path text not null unique,          -- partner-docs/<partner>/staff/<member>/<random>
  last4 text not null check (last4 ~ '^[0-9]{4}$'),
  consent_at timestamptz not null default now(),   -- the employee agreed to share it
  uploaded_by uuid default auth.uid() references auth.users (id) on delete set null,
  delete_after timestamptz,                   -- set when the employee is removed (+90 days)
  created_at timestamptz not null default now(),
  check (split_part(storage_path, '/', 1) = partner_id::text
     and split_part(storage_path, '/', 2) = 'staff'
     and split_part(storage_path, '/', 3) = member_id::text)
);
comment on table public.employee_ids is
  'Masked Aadhaar copies of shop staff: last 4 digits only, never the full number. Owner, the employee and admins read; deleted 90 days after removal.';
create index employee_ids_partner_idx on public.employee_ids (partner_id);
create index employee_ids_uploaded_by_idx on public.employee_ids (uploaded_by);
create index employee_ids_delete_after_idx on public.employee_ids (delete_after) where delete_after is not null;

alter table public.employee_ids enable row level security;
create policy "Owner, the employee or admin read the ID record" on public.employee_ids for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'manage_staff'))
         or exists (select 1 from public.partner_members m where m.id = member_id and m.user_id = (select auth.uid()))
         or (select private.is_admin()));
revoke all on table public.employee_ids from anon, authenticated;
grant select on table public.employee_ids to authenticated;   -- writes only through the RPCs below

-- Removing an employee starts the 90-day clock; bringing them back stops it.
create function private.partner_members_id_retention()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'removed' and old.status <> 'removed' then
    update public.employee_ids set delete_after = now() + interval '90 days' where member_id = new.id;
  elsif new.status <> 'removed' and old.status = 'removed' then
    update public.employee_ids set delete_after = null where member_id = new.id;
  end if;
  return new;
end;
$$;
revoke execute on function private.partner_members_id_retention() from public, anon, authenticated;
create trigger partner_members_id_retention after update of status on public.partner_members
for each row execute function private.partner_members_id_retention();

-- ---------------------------------------------------------------- storage
-- partner-docs/<partner>/staff/<member>/...: the owner already has the whole
-- shop folder; the employee gets their own staff folder.
create function private.is_own_staff_path(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select split_part(p_name, '/', 2) = 'staff' and exists (
    select 1 from public.partner_members m
    where m.id::text = split_part(p_name, '/', 3)
      and m.partner_id::text = split_part(p_name, '/', 1)
      and m.user_id = (select auth.uid()) and m.status = 'active');
$$;
revoke execute on function private.is_own_staff_path(text) from public;
grant execute on function private.is_own_staff_path(text) to authenticated;

create policy "Employees upload their own ID" on storage.objects for insert to authenticated
  with check (bucket_id = 'partner-docs' and (select private.is_own_staff_path(name)));
create policy "Employees see their own ID" on storage.objects for select to authenticated
  using (bucket_id = 'partner-docs' and (select private.is_own_staff_path(name)));
create policy "Employees remove their own ID" on storage.objects for delete to authenticated
  using (bucket_id = 'partner-docs' and (select private.is_own_staff_path(name)));

-- ---------------------------------------------------------------- invites
drop function public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean);
drop function private.create_invite(uuid, text, public.member_role, boolean, boolean, boolean);

create function private.create_invite(
  p_partner uuid, p_phone text, p_role public.member_role,
  p_can_edit_prices boolean default false, p_can_send_quotes boolean default false,
  p_can_see_customer_phone boolean default false, p_name text default null
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_code text := '';
begin
  perform private.require_perm(p_partner, 'manage_staff');
  if p_role = 'owner' then
    raise exception 'ownership is transferred by admin, not invited' using errcode = 'P0001';
  end if;
  if p_can_edit_prices and p_role <> 'manager' then
    raise exception 'only a manager can be allowed to change prices' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.partner_members m join public.profiles p on p.id = m.user_id
             where m.partner_id = p_partner and m.status = 'active' and p.phone = p_phone) then
    raise exception 'this number already works at the shop' using errcode = 'P0001';
  end if;
  -- A new invite for the same number replaces an open one.
  update public.partner_invites set revoked_at = now()
  where partner_id = p_partner and phone = p_phone and accepted_at is null and revoked_at is null;
  for i in 1..8 loop
    v_code := v_code || substr(v_alphabet, 1 + (get_byte(extensions.gen_random_bytes(1), 0) % length(v_alphabet)), 1);
  end loop;
  insert into public.partner_invites (partner_id, phone, role, can_edit_prices, can_send_quotes,
                                      can_see_customer_phone, code_hash, created_by, display_name)
  values (p_partner, p_phone, p_role, p_can_edit_prices, p_can_send_quotes, p_can_see_customer_phone,
          encode(extensions.digest(v_code, 'sha256'), 'hex'), v_user, nullif(btrim(p_name), ''));
  return v_code;
end;
$$;
revoke execute on function private.create_invite(uuid, text, public.member_role, boolean, boolean, boolean, text) from public, anon;
grant execute on function private.create_invite(uuid, text, public.member_role, boolean, boolean, boolean, text) to authenticated;

create function public.create_invite(
  p_partner uuid, p_phone text, p_role public.member_role,
  p_can_edit_prices boolean default false, p_can_send_quotes boolean default false,
  p_can_see_customer_phone boolean default false, p_name text default null
)
returns text
language sql
security invoker
set search_path = ''
begin atomic
  select private.create_invite(p_partner, p_phone, p_role, p_can_edit_prices, p_can_send_quotes, p_can_see_customer_phone, p_name);
end;
revoke execute on function public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean, text) from public, anon;
grant execute on function public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean, text) to authenticated;

-- The invite's name becomes the member's name when it's accepted.
create function private.partner_invites_name_to_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.accepted_at is not null and old.accepted_at is null and new.display_name is not null then
    update public.partner_members set display_name = new.display_name
    where partner_id = new.partner_id and user_id = new.accepted_by;
  end if;
  return new;
end;
$$;
revoke execute on function private.partner_invites_name_to_member() from public, anon, authenticated;
create trigger partner_invites_name_to_member after update of accepted_at on public.partner_invites
for each row execute function private.partner_invites_name_to_member();

-- ---------------------------------------------------------------- staff list
create function private.shop_staff(p_partner uuid)
returns table (
  member_id uuid, display_name text, employee_code text, role public.member_role, status public.member_status,
  can_edit_prices boolean, can_send_quotes boolean, can_see_customer_phone boolean, joined_at timestamptz,
  has_password boolean, id_last4 text, id_uploaded_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_perm(p_partner, 'manage_staff');
  return query
    select m.id, coalesce(m.display_name, p.display_name), m.employee_code, m.role, m.status,
           m.can_edit_prices, m.can_send_quotes, m.can_see_customer_phone, m.created_at,
           coalesce(u.encrypted_password, '') <> '', e.last4, e.created_at
    from public.partner_members m
    left join public.profiles p on p.id = m.user_id
    left join auth.users u on u.id = m.user_id
    left join public.employee_ids e on e.member_id = m.id
    where m.partner_id = p_partner
    order by m.status = 'removed', m.employee_code;
end;
$$;
revoke execute on function private.shop_staff(uuid) from public, anon;
grant execute on function private.shop_staff(uuid) to authenticated;
create function public.shop_staff(p_partner uuid)
returns table (
  member_id uuid, display_name text, employee_code text, role public.member_role, status public.member_status,
  can_edit_prices boolean, can_send_quotes boolean, can_see_customer_phone boolean, joined_at timestamptz,
  has_password boolean, id_last4 text, id_uploaded_at timestamptz
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select * from private.shop_staff(p_partner);
end;
revoke execute on function public.shop_staff(uuid) from public, anon;
grant execute on function public.shop_staff(uuid) to authenticated;

-- Open invites: name, role, last 4 digits of the number, expiry.
create function private.shop_invites(p_partner uuid)
returns table (invite_id uuid, display_name text, role public.member_role, phone_last4 text, expires_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_perm(p_partner, 'manage_staff');
  return query
    select i.id, i.display_name, i.role, right(i.phone, 4), i.expires_at
    from public.partner_invites i
    where i.partner_id = p_partner and i.accepted_at is null and i.revoked_at is null and i.expires_at > now()
    order by i.created_at desc;
end;
$$;
revoke execute on function private.shop_invites(uuid) from public, anon;
grant execute on function private.shop_invites(uuid) to authenticated;
create function public.shop_invites(p_partner uuid)
returns table (invite_id uuid, display_name text, role public.member_role, phone_last4 text, expires_at timestamptz)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select * from private.shop_invites(p_partner);
end;
revoke execute on function public.shop_invites(uuid) from public, anon;
grant execute on function public.shop_invites(uuid) to authenticated;

create function private.set_member_name(p_member uuid, p_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_partner uuid;
begin
  perform private.require_user();
  select partner_id into v_partner from public.partner_members where id = p_member;
  perform private.require_perm(v_partner, 'manage_staff');
  if length(btrim(coalesce(p_name, ''))) not between 2 and 60 then
    raise exception 'a name is 2 to 60 characters' using errcode = 'P0001';
  end if;
  update public.partner_members set display_name = btrim(p_name) where id = p_member;
end;
$$;
revoke execute on function private.set_member_name(uuid, text) from public, anon;
grant execute on function private.set_member_name(uuid, text) to authenticated;
create function public.set_member_name(p_member uuid, p_name text)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.set_member_name(p_member, p_name);
end;
revoke execute on function public.set_member_name(uuid, text) from public, anon;
grant execute on function public.set_member_name(uuid, text) to authenticated;

-- ---------------------------------------------------------------- ID records
-- The file is uploaded first (to <partner>/staff/<member>/...), then saved here.
-- The owner or the employee may save it; consent is required. Returns the
-- replaced file's path (the app deletes it through Storage).
create function private.save_employee_id(p_member uuid, p_path text, p_last4 text, p_consent boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  m public.partner_members%rowtype;
  v_old text;
begin
  perform private.require_user();
  select * into m from public.partner_members where id = p_member;
  if m.id is null or not (private.has_shop_permission(m.partner_id, 'manage_staff')
                          or (m.user_id = (select auth.uid()) and m.status = 'active')) then
    raise exception 'not allowed: employee id' using errcode = '42501';
  end if;
  if not coalesce(p_consent, false) then
    raise exception 'the employee must agree to share their ID' using errcode = 'P0001';
  end if;
  if coalesce(p_last4, '') !~ '^[0-9]{4}$' then
    raise exception 'enter the last 4 digits of the Aadhaar number' using errcode = 'P0001';
  end if;
  if not exists (select 1 from storage.objects where bucket_id = 'partner-docs' and name = p_path) then
    raise exception 'upload the file first' using errcode = 'P0001';
  end if;
  delete from public.employee_ids where member_id = p_member returning storage_path into v_old;
  insert into public.employee_ids (partner_id, member_id, storage_path, last4, delete_after)
  values (m.partner_id, p_member, p_path, p_last4,
          case when m.status = 'removed' then now() + interval '90 days' end);
  return v_old;
end;
$$;
revoke execute on function private.save_employee_id(uuid, text, text, boolean) from public, anon;
grant execute on function private.save_employee_id(uuid, text, text, boolean) to authenticated;
create function public.save_employee_id(p_member uuid, p_path text, p_last4 text, p_consent boolean)
returns text
language sql
security invoker
set search_path = ''
begin atomic
  select private.save_employee_id(p_member, p_path, p_last4, p_consent);
end;
revoke execute on function public.save_employee_id(uuid, text, text, boolean) from public, anon;
grant execute on function public.save_employee_id(uuid, text, text, boolean) to authenticated;

-- Removes the record; returns the file's path for the app to delete.
create function private.remove_employee_id(p_member uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  m public.partner_members%rowtype;
  v_old text;
begin
  perform private.require_user();
  select * into m from public.partner_members where id = p_member;
  if m.id is null or not (private.has_shop_permission(m.partner_id, 'manage_staff')
                          or (m.user_id = (select auth.uid()) and m.status = 'active')) then
    raise exception 'not allowed: employee id' using errcode = '42501';
  end if;
  delete from public.employee_ids where member_id = p_member returning storage_path into v_old;
  return v_old;
end;
$$;
revoke execute on function private.remove_employee_id(uuid) from public, anon;
grant execute on function private.remove_employee_id(uuid) to authenticated;
create function public.remove_employee_id(p_member uuid)
returns text
language sql
security invoker
set search_path = ''
begin atomic
  select private.remove_employee_id(p_member);
end;
revoke execute on function public.remove_employee_id(uuid) from public, anon;
grant execute on function public.remove_employee_id(uuid) to authenticated;

-- ---------------------------------------------------------------- my_shops
drop function public.my_shops();
create function public.my_shops()
returns table (
  partner_id uuid, shop_name text, status public.partner_status, status_reason text,
  role public.member_role, employee_code text, joined_at timestamptz,
  can_edit_prices boolean, can_send_quotes boolean, can_see_customer_phone boolean,
  member_id uuid, shop_code text
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select p.id, p.shop_name, p.status, p.status_reason, m.role, m.employee_code, m.created_at,
         m.can_edit_prices, m.can_send_quotes, m.can_see_customer_phone, m.id, p.shop_code
  from public.partner_members m
  join public.partners p on p.id = m.partner_id
  where m.user_id = (select auth.uid()) and m.status = 'active' and p.status <> 'closed'
  order by m.created_at asc;
end;
revoke execute on function public.my_shops() from public, anon;
grant execute on function public.my_shops() to authenticated;

-- ---------------------------------------------------------------- password sign-in
-- Used only by the staff-sign-in Edge Function (service role). Records every
-- attempt and refuses after 5 misses for one EMP ID in 15 minutes or 20 from
-- one network address in an hour. Returns the account's phone only to the
-- function, which signs in with it and never sends it back.
create table private.staff_login_attempts (
  id bigint generated always as identity primary key,
  account_key text not null,      -- shop code + EMP ID as typed (upper case)
  ip text not null,
  ok boolean not null,
  at timestamptz not null default now()
);
create index staff_login_attempts_account_idx on private.staff_login_attempts (account_key, at desc);
create index staff_login_attempts_ip_idx on private.staff_login_attempts (ip, at desc);
alter table private.staff_login_attempts enable row level security;   -- no policies: functions only

-- 'ok' = phone returned; 'limited' = too many misses; 'unknown' = no such active
-- member (the function answers the same as a wrong password).
create function public.staff_login_check(p_shop_code text, p_employee_code text, p_ip text)
returns table (outcome text, phone text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_key text := upper(btrim(coalesce(p_shop_code, ''))) || '/' || upper(btrim(coalesce(p_employee_code, '')));
  v_ip text := left(coalesce(nullif(btrim(p_ip), ''), 'unknown'), 64);
  v_phone text;
begin
  if (select count(*) from private.staff_login_attempts where account_key = v_key and not ok and at > now() - interval '15 minutes') >= 5
     or (select count(*) from private.staff_login_attempts where ip = v_ip and not ok and at > now() - interval '1 hour') >= 20 then
    return query select 'limited'::text, null::text;
    return;
  end if;
  select au.phone into v_phone
  from public.partners p
  join public.partner_members m on m.partner_id = p.id and m.status = 'active'
  join auth.users au on au.id = m.user_id
  where p.shop_code = upper(btrim(p_shop_code))
    and m.employee_code = upper(btrim(p_employee_code))
    and p.status <> 'closed'
    and coalesce(au.encrypted_password, '') <> '';
  return query select case when v_phone is null then 'unknown' else 'ok' end, v_phone;
end;
$$;
revoke execute on function public.staff_login_check(text, text, text) from public, anon, authenticated;
grant execute on function public.staff_login_check(text, text, text) to service_role;

-- The function reports how the password check went.
create function public.staff_login_record(p_shop_code text, p_employee_code text, p_ip text, p_ok boolean)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  insert into private.staff_login_attempts (account_key, ip, ok)
  values (upper(btrim(coalesce(p_shop_code, ''))) || '/' || upper(btrim(coalesce(p_employee_code, ''))),
          left(coalesce(nullif(btrim(p_ip), ''), 'unknown'), 64), coalesce(p_ok, false));
$$;
revoke execute on function public.staff_login_record(text, text, text, boolean) from public, anon, authenticated;
grant execute on function public.staff_login_record(text, text, text, boolean) to service_role;

-- Old attempts are trimmed by the timer job (kept 7 days).
create or replace function private.trim_staff_login_attempts()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from private.staff_login_attempts where at < now() - interval '7 days';
$$;
revoke execute on function private.trim_staff_login_attempts() from public, anon, authenticated;
select cron.schedule('dwaartak-staff-login-trim', '17 3 * * *', $$select private.trim_staff_login_attempts()$$);

-- For the ID clean-up job (service role): records due for deletion.
create function public.due_employee_ids()
returns table (id uuid, storage_path text)
language sql
stable
security definer
set search_path = ''
as $$
  select id, storage_path from public.employee_ids where delete_after is not null and delete_after < now();
$$;
revoke execute on function public.due_employee_ids() from public, anon, authenticated;
grant execute on function public.due_employee_ids() to service_role;
