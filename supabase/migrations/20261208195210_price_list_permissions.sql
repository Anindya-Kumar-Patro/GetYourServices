-- Section 4, step 5: the price list editor needs to know what the signed-in
-- person may do in each shop. my_shops() now also returns the three switches
-- the owner sets per person (edit prices, send quotes, see customer phone).
-- The database still checks every write itself (has_shop_permission); these
-- only let the app hide buttons the person can't use.

drop function public.my_shops();

create function public.my_shops()
returns table (
  partner_id uuid, shop_name text, status public.partner_status, status_reason text,
  role public.member_role, employee_code text, joined_at timestamptz,
  can_edit_prices boolean, can_send_quotes boolean, can_see_customer_phone boolean
)
language sql
stable
security invoker
set search_path = ''
begin atomic
  select p.id, p.shop_name, p.status, p.status_reason, m.role, m.employee_code, m.created_at,
         m.can_edit_prices, m.can_send_quotes, m.can_see_customer_phone
  from public.partner_members m
  join public.partners p on p.id = m.partner_id
  where m.user_id = (select auth.uid()) and m.status = 'active' and p.status <> 'closed'
  order by m.created_at asc;
end;
revoke execute on function public.my_shops() from public, anon;
grant execute on function public.my_shops() to authenticated;
