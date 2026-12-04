-- The app API pattern from here on (advisor 0029):
--   public.<rpc>   security INVOKER, a one-line SQL-standard wrapper the Data
--                  API exposes; binds to the implementation when created.
--   private.<rpc>  security DEFINER implementation with all the checks; not
--                  reachable through the API, executable by authenticated so
--                  the wrapper can call it.
-- Behaviour is unchanged; the step 3 tests cover every function.

alter function public.create_shop(text, integer, text, smallint[]) set schema private;
revoke execute on function private.create_shop(text, integer, text, smallint[]) from public, anon;
grant execute on function private.create_shop(text, integer, text, smallint[]) to authenticated;
create function public.create_shop(p_shop_name text, p_area_id integer, p_address text, p_category_ids smallint[])
returns uuid
language sql
security invoker
set search_path = ''
begin atomic
  select private.create_shop(p_shop_name, p_area_id, p_address, p_category_ids);
end;
revoke execute on function public.create_shop(text, integer, text, smallint[]) from public, anon;
grant execute on function public.create_shop(text, integer, text, smallint[]) to authenticated;

alter function public.accept_agreement(uuid, text, jsonb) set schema private;
revoke execute on function private.accept_agreement(uuid, text, jsonb) from public, anon;
grant execute on function private.accept_agreement(uuid, text, jsonb) to authenticated;
create function public.accept_agreement(p_partner uuid, p_version text, p_device_info jsonb default '{}')
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.accept_agreement(p_partner, p_version, p_device_info);
end;
revoke execute on function public.accept_agreement(uuid, text, jsonb) from public, anon;
grant execute on function public.accept_agreement(uuid, text, jsonb) to authenticated;

alter function public.agreement_needed(uuid) set schema private;
revoke execute on function private.agreement_needed(uuid) from public, anon;
grant execute on function private.agreement_needed(uuid) to authenticated;
create function public.agreement_needed(p_partner uuid)
returns boolean
language sql
security invoker
set search_path = ''
begin atomic
  select private.agreement_needed(p_partner);
end;
revoke execute on function public.agreement_needed(uuid) from public, anon;
grant execute on function public.agreement_needed(uuid) to authenticated;

alter function public.submit_shop(uuid) set schema private;
revoke execute on function private.submit_shop(uuid) from public, anon;
grant execute on function private.submit_shop(uuid) to authenticated;
create function public.submit_shop(p_partner uuid)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.submit_shop(p_partner);
end;
revoke execute on function public.submit_shop(uuid) from public, anon;
grant execute on function public.submit_shop(uuid) to authenticated;

alter function public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean) set schema private;
revoke execute on function private.create_invite(uuid, text, public.member_role, boolean, boolean, boolean) from public, anon;
grant execute on function private.create_invite(uuid, text, public.member_role, boolean, boolean, boolean) to authenticated;
create function public.create_invite(p_partner uuid, p_phone text, p_role public.member_role, p_can_edit_prices boolean default false, p_can_send_quotes boolean default false, p_can_see_customer_phone boolean default false)
returns text
language sql
security invoker
set search_path = ''
begin atomic
  select private.create_invite(p_partner, p_phone, p_role, p_can_edit_prices, p_can_send_quotes, p_can_see_customer_phone);
end;
revoke execute on function public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean) from public, anon;
grant execute on function public.create_invite(uuid, text, public.member_role, boolean, boolean, boolean) to authenticated;

alter function public.revoke_invite(uuid) set schema private;
revoke execute on function private.revoke_invite(uuid) from public, anon;
grant execute on function private.revoke_invite(uuid) to authenticated;
create function public.revoke_invite(p_invite uuid)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.revoke_invite(p_invite);
end;
revoke execute on function public.revoke_invite(uuid) from public, anon;
grant execute on function public.revoke_invite(uuid) to authenticated;

alter function public.accept_invite(text) set schema private;
revoke execute on function private.accept_invite(text) from public, anon;
grant execute on function private.accept_invite(text) to authenticated;
create function public.accept_invite(p_code text)
returns uuid
language sql
security invoker
set search_path = ''
begin atomic
  select private.accept_invite(p_code);
end;
revoke execute on function public.accept_invite(text) from public, anon;
grant execute on function public.accept_invite(text) to authenticated;

alter function public.update_member(uuid, public.member_role, public.member_status, boolean, boolean, boolean) set schema private;
revoke execute on function private.update_member(uuid, public.member_role, public.member_status, boolean, boolean, boolean) from public, anon;
grant execute on function private.update_member(uuid, public.member_role, public.member_status, boolean, boolean, boolean) to authenticated;
create function public.update_member(p_member uuid, p_role public.member_role, p_status public.member_status, p_can_edit_prices boolean, p_can_send_quotes boolean, p_can_see_customer_phone boolean)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.update_member(p_member, p_role, p_status, p_can_edit_prices, p_can_send_quotes, p_can_see_customer_phone);
end;
revoke execute on function public.update_member(uuid, public.member_role, public.member_status, boolean, boolean, boolean) from public, anon;
grant execute on function public.update_member(uuid, public.member_role, public.member_status, boolean, boolean, boolean) to authenticated;

alter function public.leave_shop(uuid) set schema private;
revoke execute on function private.leave_shop(uuid) from public, anon;
grant execute on function private.leave_shop(uuid) to authenticated;
create function public.leave_shop(p_partner uuid)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.leave_shop(p_partner);
end;
revoke execute on function public.leave_shop(uuid) from public, anon;
grant execute on function public.leave_shop(uuid) to authenticated;

alter function public.admin_set_shop_status(uuid, public.partner_status, text) set schema private;
revoke execute on function private.admin_set_shop_status(uuid, public.partner_status, text) from public, anon;
grant execute on function private.admin_set_shop_status(uuid, public.partner_status, text) to authenticated;
create function public.admin_set_shop_status(p_partner uuid, p_status public.partner_status, p_reason text)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.admin_set_shop_status(p_partner, p_status, p_reason);
end;
revoke execute on function public.admin_set_shop_status(uuid, public.partner_status, text) from public, anon;
grant execute on function public.admin_set_shop_status(uuid, public.partner_status, text) to authenticated;

alter function public.admin_clear_shop_review(uuid, text) set schema private;
revoke execute on function private.admin_clear_shop_review(uuid, text) from public, anon;
grant execute on function private.admin_clear_shop_review(uuid, text) to authenticated;
create function public.admin_clear_shop_review(p_partner uuid, p_reason text)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.admin_clear_shop_review(p_partner, p_reason);
end;
revoke execute on function public.admin_clear_shop_review(uuid, text) from public, anon;
grant execute on function public.admin_clear_shop_review(uuid, text) to authenticated;

alter function public.admin_verify_women_tailors(uuid, boolean, text) set schema private;
revoke execute on function private.admin_verify_women_tailors(uuid, boolean, text) from public, anon;
grant execute on function private.admin_verify_women_tailors(uuid, boolean, text) to authenticated;
create function public.admin_verify_women_tailors(p_partner uuid, p_verified boolean, p_reason text)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.admin_verify_women_tailors(p_partner, p_verified, p_reason);
end;
revoke execute on function public.admin_verify_women_tailors(uuid, boolean, text) from public, anon;
grant execute on function public.admin_verify_women_tailors(uuid, boolean, text) to authenticated;

alter function public.admin_set_commission(uuid, integer, date, text, bigint, bigint) set schema private;
revoke execute on function private.admin_set_commission(uuid, integer, date, text, bigint, bigint) from public, anon;
grant execute on function private.admin_set_commission(uuid, integer, date, text, bigint, bigint) to authenticated;
create function public.admin_set_commission(p_partner uuid, p_rate_bps integer, p_effective_from date, p_reason text, p_min_fee_paise bigint default null, p_flat_monthly_paise bigint default null)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.admin_set_commission(p_partner, p_rate_bps, p_effective_from, p_reason, p_min_fee_paise, p_flat_monthly_paise);
end;
revoke execute on function public.admin_set_commission(uuid, integer, date, text, bigint, bigint) from public, anon;
grant execute on function public.admin_set_commission(uuid, integer, date, text, bigint, bigint) to authenticated;

alter function public.admin_transfer_ownership(uuid, uuid, text) set schema private;
revoke execute on function private.admin_transfer_ownership(uuid, uuid, text) from public, anon;
grant execute on function private.admin_transfer_ownership(uuid, uuid, text) to authenticated;
create function public.admin_transfer_ownership(p_partner uuid, p_new_owner uuid, p_reason text)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.admin_transfer_ownership(p_partner, p_new_owner, p_reason);
end;
revoke execute on function public.admin_transfer_ownership(uuid, uuid, text) from public, anon;
grant execute on function public.admin_transfer_ownership(uuid, uuid, text) to authenticated;

alter function public.admin_review_document(uuid, public.doc_status, text) set schema private;
revoke execute on function private.admin_review_document(uuid, public.doc_status, text) from public, anon;
grant execute on function private.admin_review_document(uuid, public.doc_status, text) to authenticated;
create function public.admin_review_document(p_document uuid, p_status public.doc_status, p_note text)
returns void
language sql
security invoker
set search_path = ''
begin atomic
  select private.admin_review_document(p_document, p_status, p_note);
end;
revoke execute on function public.admin_review_document(uuid, public.doc_status, text) from public, anon;
grant execute on function public.admin_review_document(uuid, public.doc_status, text) to authenticated;
