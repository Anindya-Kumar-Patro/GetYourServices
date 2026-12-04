-- Shared pgTAP fixtures, inlined by tool/db_test.sh into every test file
-- (inside the file's transaction, so everything here rolls back).
--
--   select tests.create_user('asha');                 -- auth user + profile
--   select tests.create_user('ravi', '+919800000001'); -- with verified phone
--   select tests.make_admin('boss', 'super_admin');
--   select tests.login_as('asha');                    -- role authenticated, aal1
--   select tests.login_as('boss', 'aal2');            -- MFA-verified session
--   select tests.claims_for('boss', 'aal2');          -- claims only (to call private helpers)
--   select tests.as_anon();
--   select tests.logout();                            -- back to the test owner
--   tests.uid('asha')                                 -- the user's id
--   select tests.remember('shop', public.create_shop(...)::text);  tests.val('shop')
--
-- Every helper returns a '# ctx: ...' line so it can sit in the TAP stream.

create schema tests;
grant usage on schema tests to public;

create table tests.users (name text primary key, id uuid not null);
grant select on tests.users to public;

create function tests.uid(p_name text)
returns uuid
language sql
stable
as $$
  select id from tests.users where name = p_name;
$$;

create function tests.create_user(p_name text, p_phone text default null)
returns text
language plpgsql
as $$
declare
  v uuid := gen_random_uuid();
begin
  insert into auth.users (
    instance_id, id, aud, role, email, phone, phone_confirmed_at,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
  ) values (
    '00000000-0000-0000-0000-000000000000', v, 'authenticated', 'authenticated',
    p_name || '@test.dwaartak.example', nullif(ltrim(p_phone, '+'), ''),
    case when p_phone is not null then now() end,
    now(), '{"provider": "email", "providers": ["email"]}', '{}', now(), now()
  );
  insert into tests.users (name, id) values (p_name, v);
  return '# ctx: created ' || p_name;
end;
$$;

create function tests.make_admin(p_name text, p_role public.admin_role)
returns text
language plpgsql
as $$
begin
  insert into public.platform_admins (user_id, role) values (tests.uid(p_name), p_role);
  return '# ctx: ' || p_name || ' is ' || p_role;
end;
$$;

create function tests.login_as(p_name text, p_aal text default 'aal1')
returns text
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', json_build_object(
    'sub', tests.uid(p_name), 'role', 'authenticated', 'aal', p_aal
  )::text, true);
  execute 'set local role authenticated';
  return '# ctx: as ' || p_name || ' (' || p_aal || ')';
end;
$$;

-- Claims only, role unchanged: lets the test owner call private helpers
-- "as" a user (apps can't reach the private schema at all).
create function tests.claims_for(p_name text, p_aal text default 'aal1')
returns text
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', json_build_object(
    'sub', tests.uid(p_name), 'role', 'authenticated', 'aal', p_aal
  )::text, true);
  return '# ctx: claims of ' || p_name || ' (' || p_aal || ')';
end;
$$;

create function tests.as_anon()
returns text
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', '{"role": "anon"}', true);
  execute 'set local role anon';
  return '# ctx: as anon';
end;
$$;

create function tests.logout()
returns text
language plpgsql
as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  return '# ctx: test owner';
end;
$$;

-- Values captured during a test (shop ids, invite codes...).
create table tests.vals (name text primary key, val text not null);
grant select, insert, update on tests.vals to public;

create function tests.remember(p_name text, p_val text)
returns text
language sql
as $$
  insert into tests.vals (name, val) values (p_name, p_val)
  on conflict (name) do update set val = excluded.val;
  select '# ctx: remembered ' || p_name;
$$;

create function tests.val(p_name text)
returns text
language sql
stable
as $$
  select val from tests.vals where name = p_name;
$$;

-- Shortcut for tests that need a live shop (skips submit + review).
-- Call it as the test owner (after tests.logout()).
create function tests.make_live(p_partner uuid)
returns text
language plpgsql
as $$
begin
  update public.partners set status = 'live', verified_at = now() where id = p_partner;
  return '# ctx: shop live';
end;
$$;

grant execute on all functions in schema tests to public;
