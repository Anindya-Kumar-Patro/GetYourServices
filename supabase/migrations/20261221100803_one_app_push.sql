-- One Dwaartak app for customers and shops (docs/sections/SECTION_5_MERGE.md).
-- Its devices register once as app 'both' and get every push for that
-- person, customer and shop alike; the push carries its audience so a tap
-- opens the right mode. 'customer' and 'partner' stay valid for builds of
-- the two old apps that are still installed.

alter table public.push_tokens drop constraint push_tokens_app_check;
alter table public.push_tokens add constraint push_tokens_app_check
  check (app in ('customer', 'partner', 'both'));

-- As before (20261210071753), plus 'both' tokens for every audience.
create or replace function public.claim_push_batch(p_limit integer default 100)
returns table (id uuid, kind text, params jsonb, order_id uuid, thread_id uuid, urgent boolean,
               audience text, language text, tokens text[])
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
  with due as (
    select n.id from public.notifications n
    where (n.push_status = 'queued' and n.push_after <= now())
       or (n.push_status = 'sending' and n.pushed_at < now() - interval '10 minutes')
    order by n.urgent desc, n.push_after
    limit least(greatest(coalesce(p_limit, 100), 1), 500)
    for update skip locked
  ), claimed as (
    update public.notifications n
    set push_status = 'sending', push_attempts = n.push_attempts + 1, pushed_at = now()
    from due where n.id = due.id
    returning n.*
  )
  select c.id, c.kind, c.params, c.order_id, c.thread_id, c.urgent, c.audience,
         coalesce(pr.language, 'en'),
         coalesce((select array_agg(t.token order by t.last_seen_at desc) from public.push_tokens t
                   where t.user_id = c.user_id
                     and t.app in ('both', case c.audience when 'shop' then 'partner' else 'customer' end)), '{}')
  from claimed c
  left join public.profiles pr on pr.id = c.user_id;
end;
$$;

revoke execute on function public.claim_push_batch(integer) from public, anon, authenticated;
grant execute on function public.claim_push_batch(integer) to service_role;
