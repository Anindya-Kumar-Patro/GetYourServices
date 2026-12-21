-- pgTAP: one Dwaartak app for customers and shops — a device registered as
-- 'both' gets the person's pushes for both audiences; old app tokens still
-- get only their own.
begin;
create extension if not exists pgtap with schema extensions;

select plan(6);

select tests.create_user('olga', '+919811111111');

select tests.login_as('olga');
SELECT public.register_push_token('olga-one-app-token-000000001', 'both', 'android');
SELECT public.register_push_token('olga-old-partner-token-00001', 'partner', 'android');
SELECT public.register_push_token('olga-old-customer-token-0001', 'customer', 'web');
select is((select app from public.push_tokens where token = 'olga-one-app-token-000000001'), 'both',
  'the one app registers its device for both modes');
select throws_ok($$select public.register_push_token('olga-bad-app-token-000000001', 'pro', 'android')$$,
  '23514', null, 'only known apps');
select tests.logout();

-- Only this test's notifications are due.
UPDATE public.notifications set push_status = 'skipped' where push_status in ('queued', 'sending');
select tests.remember('n_shop', private.notify(tests.uid('olga'), 'shop', 'new_request', '{}', p_urgent => true)::text);
select tests.remember('n_cust', private.notify(tests.uid('olga'), 'customer', 'request_accepted', '{}', p_urgent => true)::text);

set local role service_role;
CREATE temp table claimed as select * from public.claim_push_batch(500);
reset role;
select is((select count(*)::int from claimed), 2, 'both are claimed');
select results_eq($$select array(select unnest(tokens) order by 1) from claimed where id = tests.val('n_shop')::uuid$$,
  $$values (array['olga-old-partner-token-00001', 'olga-one-app-token-000000001'])$$,
  'a shop push goes to the one app and the old shop app');
select results_eq($$select array(select unnest(tokens) order by 1) from claimed where id = tests.val('n_cust')::uuid$$,
  $$values (array['olga-old-customer-token-0001', 'olga-one-app-token-000000001'])$$,
  'a customer push goes to the one app and the old customer app');
select is((select audience from claimed where id = tests.val('n_shop')::uuid), 'shop',
  'the push says its audience, so a tap opens the right mode');

select * from finish();
rollback;
