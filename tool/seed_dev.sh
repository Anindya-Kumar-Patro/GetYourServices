#!/usr/bin/env bash
# Loads sample data (supabase/seed/dev_seed.sql) into the DEV project only.
# Re-runnable: replaces the previous sample rows. Refuses any other project.
set -euo pipefail
cd "$(dirname "$0")/.."
dev_ref="dkehjmdkydsdjxffzsgs"
linked="$(cat supabase/.temp/project-ref 2>/dev/null || true)"
if [ "$linked" != "$dev_ref" ]; then
  echo "refusing: linked project is '${linked:-none}', not dev ($dev_ref)" >&2
  exit 1
fi
supabase db query --remote --yes --output-format json -f supabase/seed/dev_seed.sql </dev/null
