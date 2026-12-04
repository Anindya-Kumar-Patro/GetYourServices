-- One SELECT policy per table and role (advisor 0006: each extra permissive
-- policy runs for every row). Same access as before: own row, or an admin
-- in an MFA-verified session.

drop policy "Users read their own profile" on public.profiles;
drop policy "Admins read profiles" on public.profiles;
create policy "Users read their own profile; admins read all" on public.profiles
for select to authenticated
using ((select auth.uid()) = id or (select private.is_admin()));

drop policy "Users read their own consents" on public.consents;
drop policy "Admins read consents" on public.consents;
create policy "Users read their own consents; admins read all" on public.consents
for select to authenticated
using ((select auth.uid()) = user_id or (select private.is_admin()));
