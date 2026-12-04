#!/usr/bin/env bash
# Grants platform admin to an existing account on the linked project.
# The only way anyone becomes admin: no app can do this (docs/DECISIONS.md).
# The email comes from the environment so it never lands in the public repo.
#
#   ADMIN_EMAIL=you@example.com tool/grant_admin.sh            # super_admin
#   ADMIN_EMAIL=you@example.com ADMIN_ROLE=support tool/grant_admin.sh
#   ADMIN_EMAIL=you@example.com ADMIN_REVOKE=1 tool/grant_admin.sh
#
# The person must have signed in once (so the account exists) and must set up
# an authenticator app: admin rights only apply in MFA-verified sessions.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ADMIN_EMAIL:?set ADMIN_EMAIL}"
role="${ADMIN_ROLE:-super_admin}"
case "$role" in super_admin|support) ;; *) echo "ADMIN_ROLE must be super_admin or support" >&2; exit 2;; esac
case "$ADMIN_EMAIL" in *\'*|*\\*) echo "unexpected characters in ADMIN_EMAIL" >&2; exit 2;; esac

if [ "${ADMIN_REVOKE:-0}" = "1" ]; then
  sql="with d as (delete from public.platform_admins pa using auth.users u
         where pa.user_id = u.id and lower(u.email) = lower('$ADMIN_EMAIL') returning 1)
       select count(*) as revoked from d;"
else
  sql="with u as (select id from auth.users where lower(email) = lower('$ADMIN_EMAIL')),
       g as (insert into public.platform_admins (user_id, role, note)
             select id, '$role', 'tool/grant_admin.sh' from u
             on conflict (user_id) do update set role = excluded.role
             returning role)
       select (select count(*) from u) as accounts_found, (select role::text from g) as role;"
fi
supabase db query --remote --yes "$sql" </dev/null
