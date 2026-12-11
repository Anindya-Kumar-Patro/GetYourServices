-- Section 5 step 5: the shop counter.
-- 1. receive_items(): the shop records what it received line by line:
--    actual count or weight, tag number, and a price for items the shop
--    prices on seeing them (quote only, or "from" prices). The final amount
--    is worked out from the lines with the frozen unit prices, then
--    record_receipt() (Section 2) applies the rule: more than 15 % above the
--    estimate needs the customer's approval first, with a reason the
--    customer reads (orders.final_amount_note).
-- 2. Notifications: the customer is asked to approve a higher amount and is
--    told when the ready date moves; the shop hears when the customer
--    approves. A customer who approved isn't also told "the shop has your
--    items".

alter table public.orders
  add column final_amount_note text check (length(final_amount_note) <= 500);
comment on column public.orders.final_amount_note is
  'Why the final amount is higher than the estimate (shown to the customer when approval is needed).';

-- ---------------------------------------------------------------- receive
-- p_items: [{"id": order_item uuid, "qty": n, "weight_g": n, "tag_no": "A12",
--            "unit_price_paise": n}] (all keys but id optional).
create function private.receive_items(p_order uuid, p_items jsonb, p_note text default null)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  it jsonb;
  i public.order_items%rowtype;
  v_final bigint;
  v_missing integer;
  v_result text;
  v_shop text;
begin
  select * into o from public.orders where id = p_order for update;
  if o.id is null then
    raise exception 'unknown order' using errcode = 'P0001';
  end if;
  perform private.require_perm(o.partner_id, 'update_orders');
  if o.status <> 'accepted' or o.flow_type <> 'quick_job' then
    raise exception 'items can be received only on an accepted quick job' using errcode = 'P0001';
  end if;
  if jsonb_typeof(coalesce(p_items, '[]')) <> 'array' then
    raise exception 'items must be a list' using errcode = 'P0001';
  end if;

  for it in select * from jsonb_array_elements(coalesce(p_items, '[]')) loop
    select * into i from public.order_items where id = (it ->> 'id')::uuid and order_id = p_order;
    if i.id is null then
      raise exception 'an item is not part of this order' using errcode = 'P0001';
    end if;
    if it ? 'qty' and ((it ->> 'qty')::numeric <= 0 or (it ->> 'qty')::numeric > 100) then
      raise exception 'quantity must be between 1 and 100' using errcode = 'P0001';
    end if;
    if it ? 'weight_g' and ((it ->> 'weight_g')::integer <= 0 or (it ->> 'weight_g')::integer > 100000) then
      raise exception 'weight must be between 1 g and 100 kg' using errcode = 'P0001';
    end if;
    if it ? 'unit_price_paise' and i.pricing_mode not in ('quote_only', 'from') then
      raise exception 'this item has a fixed price' using errcode = 'P0001';
    end if;
    if it ? 'unit_price_paise' and ((it ->> 'unit_price_paise')::bigint < 0 or (it ->> 'unit_price_paise')::bigint > 10000000) then
      raise exception 'enter a price for every item' using errcode = 'P0001';
    end if;
    update public.order_items set
      qty = coalesce((it ->> 'qty')::numeric, qty),
      weight_g = coalesce((it ->> 'weight_g')::integer, weight_g),
      tag_no = case when it ? 'tag_no' then nullif(left(btrim(it ->> 'tag_no'), 20), '') else tag_no end,
      unit_price_paise = coalesce((it ->> 'unit_price_paise')::bigint, unit_price_paise)
    where id = i.id;
  end loop;

  select count(*) into v_missing from public.order_items where order_id = p_order and unit_price_paise is null;
  if v_missing > 0 then
    raise exception 'enter a price for every item' using errcode = 'P0001';
  end if;
  select sum(case when pricing_mode = 'per_kg' then round(unit_price_paise * coalesce(weight_g, 1000) / 1000.0)
                  else round(unit_price_paise * qty) end)::bigint
  into v_final from public.order_items where order_id = p_order;

  v_result := private.record_receipt(p_order, v_final, p_note);
  if v_result = 'approval_needed' then
    update public.orders set final_amount_note = left(btrim(p_note), 500) where id = p_order;
    select shop_name into v_shop from public.partners where id = o.partner_id;
    perform private.notify(o.customer_id, 'customer', 'approve_amount',
      jsonb_build_object('shop_name', v_shop, 'order_code', o.code, 'amount_paise', v_final),
      o.id, null, o.partner_id, 'approve:' || o.id || ':' || v_final, false);
  else
    update public.orders set final_amount_note = null where id = p_order;
  end if;
  return v_result;
end;
$$;

create function public.receive_items(p_order uuid, p_items jsonb, p_note text default null)
returns text language sql security invoker set search_path = ''
begin atomic select private.receive_items(p_order, p_items, p_note); end;

-- ---------------------------------------------------------------- ready date
create or replace function private.revise_ready_date(p_order uuid, p_new_date date, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_shop text;
begin
  select * into o from public.orders where id = p_order for update;
  perform private.require_perm(o.partner_id, 'update_orders');
  if o.status not in ('accepted', 'confirmed', 'measuring', 'in_progress', 'trial_ready', 'alteration_after_trial', 'received') then
    raise exception 'the ready date cannot change now' using errcode = 'P0001';
  end if;
  if coalesce(length(btrim(p_reason)), 0) < 2 then
    raise exception 'a reason is required' using errcode = 'P0001';
  end if;
  if p_new_date < private.today_ist() then
    raise exception 'the new date has passed' using errcode = 'P0001';
  end if;
  update public.orders set revised_ready_date = p_new_date, revision_count = revision_count + 1 where id = p_order;
  insert into public.order_events (order_id, kind, from_status, to_status, actor_id, actor_role, employee_code, note)
  values (p_order, 'date_revised', o.status, o.status, (select auth.uid()), 'shop', private.my_employee_code(o.partner_id),
          to_char(p_new_date, 'YYYY-MM-DD') || ': ' || p_reason);
  select shop_name into v_shop from public.partners where id = o.partner_id;
  perform private.notify(o.customer_id, 'customer', 'ready_date_revised',
    jsonb_build_object('shop_name', v_shop, 'order_code', o.code, 'date', to_char(p_new_date, 'YYYY-MM-DD')),
    o.id, null, o.partner_id, 'revised:' || o.id || ':' || p_new_date, false);
end;
$$;

-- ---------------------------------------------------------------- events
create or replace function private.notify_order_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_shop text;
  v_params jsonb;
  v_kind text;
  v_by_customer boolean := (select auth.uid()) is not distinct from new.customer_id;
begin
  if new.source <> 'app' then
    return null;
  end if;
  select shop_name into v_shop from public.partners where id = new.partner_id;
  v_params := jsonb_build_object('order_code', new.code, 'shop_name', v_shop);

  if tg_op = 'INSERT' then
    if new.status in ('requested', 'hold_requested') then
      perform private.notify_shop(new.partner_id, 'new_request', jsonb_build_object('order_code', new.code),
                                  new.id, null, 'request:' || new.id, true);
    end if;
    return null;
  end if;
  if new.status is not distinct from old.status then
    return null;
  end if;

  -- To the customer (not about their own action).
  v_kind := case
    when v_by_customer then null
    when new.status = 'accepted' then 'request_accepted'
    when new.status = 'declined' then 'request_declined'
    when new.status = 'expired' then 'request_expired'
    when new.status = 'cancelled_by_partner' then 'order_cancelled_by_shop'
    when new.status = 'received' then 'items_received'
    when new.status = 'ready' then 'order_ready'
  end;
  if v_kind is not null then
    perform private.notify(new.customer_id, 'customer', v_kind, v_params, new.id, null, new.partner_id,
                           v_kind || ':' || new.id, false);
  end if;

  -- To the shop.
  v_kind := case
    when new.status = 'cancelled_by_customer' then 'request_cancelled'
    when new.status = 'expired' then 'request_missed'
    when new.status = 'received' and v_by_customer then 'amount_approved'
  end;
  if v_kind is not null then
    perform private.notify_shop(new.partner_id, v_kind, jsonb_build_object('order_code', new.code),
                                new.id, null, v_kind || ':' || new.id, false);
  end if;
  return null;
end;
$$;

do $$
begin
  execute 'revoke execute on function private.receive_items(uuid, jsonb, text) from public, anon';
  execute 'grant execute on function private.receive_items(uuid, jsonb, text) to authenticated';
  execute 'revoke execute on function public.receive_items(uuid, jsonb, text) from public, anon';
  execute 'grant execute on function public.receive_items(uuid, jsonb, text) to authenticated';
end $$;
