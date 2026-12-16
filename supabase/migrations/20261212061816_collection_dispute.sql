-- Section 5 step 7: collection.
-- A problem reported after the items are collected ("Something's wrong")
-- moves the order to disputed, so the 72-hour auto-complete and the
-- commission wait for Dwaartak (admin, step 8). Before collection a report
-- doesn't change the order. Everything else for collection exists already:
-- get_order_bill() (step 1: the bill and the shop's UPI ID), deliver_order()
-- (Section 2: amount and cash / UPI), completion by the customer or after
-- 72 hours, and the commission record on completion.

create or replace function private.raise_order_issue(p_order uuid, p_reason text, p_note text default null,
                                          p_photo_paths text[] default '{}')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := private.require_user();
  o public.orders%rowtype;
  v_note text := nullif(btrim(p_note), '');
  v_path text;
  v_id uuid;
begin
  select * into o from public.orders where id = p_order;
  if o.id is null or o.customer_id is distinct from v_user then
    raise exception 'unknown order' using errcode = 'P0001';
  end if;
  if coalesce(o.completed_at, o.cancelled_at, now()) < now() - interval '30 days' then
    raise exception 'problems can be reported until 30 days after the order ends' using errcode = 'P0001';
  end if;
  if p_reason = 'other' and v_note is null then
    raise exception 'tell us what happened' using errcode = 'P0001';
  end if;
  if cardinality(coalesce(p_photo_paths, '{}')) > 3 then
    raise exception 'up to 3 photos' using errcode = 'P0001';
  end if;
  foreach v_path in array coalesce(p_photo_paths, '{}') loop
    if private.path_uuid(v_path) is distinct from o.id or not exists (
        select 1 from storage.objects
        where bucket_id = 'order-media' and name = v_path and (owner_id = v_user::text or owner = v_user)) then
      raise exception 'photo not found' using errcode = 'P0001';
    end if;
  end loop;
  if exists (select 1 from public.order_issues where order_id = o.id and status <> 'resolved') then
    raise exception 'a problem is already open for this order' using errcode = 'P0001';
  end if;
  insert into public.order_issues (order_id, customer_id, partner_id, reason, note, photo_paths)
  values (o.id, v_user, o.partner_id, p_reason, v_note, coalesce(p_photo_paths, '{}'))
  returning id into v_id;
  -- After collection a problem holds the order: it isn't completed (and no
  -- commission is recorded) until Dwaartak resolves it.
  if o.status = 'delivered' then
    perform private.apply_transition(o.id, 'disputed', 'customer', p_reason);
  end if;
  return v_id;
end;
$$;
