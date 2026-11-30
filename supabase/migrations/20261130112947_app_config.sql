-- app_config: server-side switches every app reads at start-up.
-- One row (id = 1). Anyone may read it, signed in or not; no app user may
-- write it. Admins change it from the dashboard or a later admin function
-- running as a privileged role.

create table public.app_config (
  id smallint primary key default 1 check (id = 1),
  -- Oldest app version allowed to run ("major.minor.patch"). Older builds
  -- show the force-update screen.
  min_version text not null default '0.1.0'
    check (min_version ~ '^\d+\.\d+\.\d+$'),
  -- True shows every app the maintenance screen.
  maintenance_mode boolean not null default false,
  updated_at timestamptz not null default now()
);

comment on table public.app_config is
  'Single-row app switches read at start-up: min_version (force update) and maintenance_mode.';

-- Keep updated_at honest on every change.
create function public.app_config_touch_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Not callable through the API: only the trigger uses it.
revoke execute on function public.app_config_touch_updated_at() from public, anon, authenticated;

create trigger app_config_touch_updated_at
before update on public.app_config
for each row execute function public.app_config_touch_updated_at();

-- Row-level security: default deny, then one read policy.
alter table public.app_config enable row level security;

create policy "Anyone can read app config"
on public.app_config
for select
to anon, authenticated
using (true);

-- Table privileges match the policy exactly: read only. (Explicit, so the
-- result does not depend on the project's Data API default grants.)
revoke all on table public.app_config from anon, authenticated;
grant select on table public.app_config to anon, authenticated;

insert into public.app_config (id, min_version, maintenance_mode)
values (1, '0.1.0', false);
