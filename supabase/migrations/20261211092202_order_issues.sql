-- Section 5 step 6: "Get help with this order" → report a problem to
-- Dwaartak (spec §6 help / disputes): late, poor work, damaged, overcharged,
-- lost item, no-show, or something else; a note and up to 3 photos; a
-- status the customer can follow. Dwaartak handles it (admin website, step
-- 8); the shop isn't shown the report. One open report per order; reports
-- can be made until 30 days after the order ends. Changing the order itself
-- (disputed after collection) stays with step 7.

create table public.order_issues (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  customer_id uuid not null references auth.users (id) on delete cascade,
  partner_id uuid not null references public.partners (id) on delete cascade,
  reason text not null check (reason in ('late', 'poor_work', 'damaged', 'overcharged', 'lost_item', 'no_show', 'other')),
  note text check (length(btrim(note)) between 1 and 1000),
  photo_paths text[] not null default '{}' check (cardinality(photo_paths) <= 3),
  status text not null default 'open' check (status in ('open', 'in_review', 'resolved')),
  resolution_note text check (length(resolution_note) <= 1000),
  resolved_by uuid references auth.users (id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  check (reason <> 'other' or note is not null),
  check ((status = 'resolved') = (resolved_at is not null))
);
comment on table public.order_issues is
  'Problems a customer reports on an order, for Dwaartak support. Notes may hold personal details: never in logs.';
create unique index order_issues_one_open_idx on public.order_issues (order_id) where status <> 'resolved';
create index order_issues_customer_idx on public.order_issues (customer_id, created_at desc);
create index order_issues_partner_idx on public.order_issues (partner_id);
create index order_issues_status_idx on public.order_issues (status, created_at);
create index order_issues_resolved_by_idx on public.order_issues (resolved_by);

create function private.raise_order_issue(p_order uuid, p_reason text, p_note text default null,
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
  return v_id;
end;
$$;

create function public.raise_order_issue(p_order uuid, p_reason text, p_note text default null,
                                         p_photo_paths text[] default '{}')
returns uuid language sql security invoker set search_path = ''
begin atomic select private.raise_order_issue(p_order, p_reason, p_note, p_photo_paths); end;

alter table public.order_issues enable row level security;
create policy "Customers read their reports; admins all" on public.order_issues for select to authenticated
  using ((select auth.uid()) = customer_id or (select private.is_admin()));
revoke all on table public.order_issues from anon, authenticated;
grant select on table public.order_issues to authenticated;

do $$
begin
  execute 'revoke execute on function private.raise_order_issue(uuid, text, text, text[]) from public, anon';
  execute 'grant execute on function private.raise_order_issue(uuid, text, text, text[]) to authenticated';
  execute 'revoke execute on function public.raise_order_issue(uuid, text, text, text[]) from public, anon';
  execute 'grant execute on function public.raise_order_issue(uuid, text, text, text[]) to authenticated';
end $$;
