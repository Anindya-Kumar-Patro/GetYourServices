-- pgTAP: removing a brand-new Google-only account before linking Google to
-- an existing mobile account.
begin;
create extension if not exists pgtap with schema extensions;

select plan(9);

-- ------------------------------------------------------------ fixtures
select tests.create_user('gina');                    -- fresh Google sign-in: no phone
select tests.create_user('gary');                    -- Google-only but already gave consents
select tests.create_user('mona', '+919844444444');   -- has a verified mobile
INSERT into public.consents (user_id, purpose, granted, policy_version, source)
  values (tests.uid('gary'), 'terms', true, '2026-12', 'customer_app');

-- ------------------------------------------------------------ who may call it
select tests.as_anon();
select throws_ok($$select public.delete_unverified_account()$$, '42501', null, 'anon cannot call it');
select tests.logout();

-- ------------------------------------------------------------ refusals
select tests.login_as('mona');
select throws_like($$select public.delete_unverified_account()$$, '%verified mobile%',
  'an account with a verified mobile is never removed this way');
select tests.logout();
select ok(exists (select 1 from auth.users where id = tests.uid('mona')), 'that account is untouched');

select tests.login_as('gary');
select throws_like($$select public.delete_unverified_account()$$, '%already in use%',
  'an account that has consents (or orders, family, shop) is refused');
select tests.logout();
select ok(exists (select 1 from auth.users where id = tests.uid('gary')), 'and kept');

-- ------------------------------------------------------------ the allowed case
select tests.login_as('gina');
select lives_ok($$select public.delete_unverified_account()$$, 'a fresh Google-only account removes itself');
select tests.logout();
select ok(not exists (select 1 from auth.users where id = tests.uid('gina')), 'its auth user is gone');
select ok(not exists (select 1 from public.profiles where id = tests.uid('gina')), 'and its profile with it');

-- ------------------------------------------------------------ nobody else's account
select ok(
  not exists (
    select 1 from information_schema.routine_privileges
    where routine_schema = 'public' and routine_name = 'delete_unverified_account' and grantee in ('anon', 'PUBLIC')
  ),
  'not granted to anon or PUBLIC'
);

select * from finish();
rollback;
