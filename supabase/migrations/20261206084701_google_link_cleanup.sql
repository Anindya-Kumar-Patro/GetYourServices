-- Google sign-in (customer app, 2026-12-06): every account still needs a
-- verified mobile. When a person signs in with Google and the mobile they
-- then verify already belongs to an older account, the app links Google to
-- that older account. The Google identity can only be linked once, so the
-- brand-new Google-only account is removed first, by its own owner, through
-- this function. It refuses any account that has a verified mobile or has
-- done anything (orders, shop membership, family, consents).

create function private.delete_unverified_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
begin
  if exists (select 1 from auth.users where id = v_user and coalesce(phone, '') <> '') then
    raise exception 'this account has a verified mobile number' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.orders where customer_id = v_user)
     or exists (select 1 from public.partner_members where user_id = v_user)
     or exists (select 1 from public.family_members where customer_id = v_user)
     or exists (select 1 from public.consents where user_id = v_user) then
    raise exception 'this account is already in use' using errcode = 'P0001';
  end if;
  delete from auth.users where id = v_user;
end;
$$;

create function public.delete_unverified_account()
returns void language sql security invoker set search_path = ''
begin atomic select private.delete_unverified_account(); end;

revoke execute on function private.delete_unverified_account() from public, anon;
grant execute on function private.delete_unverified_account() to authenticated;
revoke execute on function public.delete_unverified_account() from public, anon;
grant execute on function public.delete_unverified_account() to authenticated;
