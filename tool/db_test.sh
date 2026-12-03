#!/usr/bin/env bash
# Runs pgTAP files in supabase/tests/database against the linked cloud project,
# without Docker. `supabase test db --remote` needs Docker for pg_prove, so each
# file is sent through `supabase db query --remote`. That returns only the last
# result set, and pgTAP keeps counters, not one row per assertion, so before the
# file's closing `rollback;` we read pgTAP's session counters (`__tcache__` plan
# and failed, `__tresults___numb_seq` for assertions run) and print a summary.
# To see which assertion failed, comment out the others or bisect the file.
# Each file still rolls back: nothing persists in the database.
#
# Usage: tool/db_test.sh [test-file ...]   (default: all *.test.sql)
set -euo pipefail
cd "$(dirname "$0")/.."

files=("$@")
if [ ${#files[@]} -eq 0 ]; then
  files=(supabase/tests/database/*.test.sql)
fi

tmp="$(mktemp -t gys_dbtest.XXXXXX)"
trap 'rm -f "$tmp"' EXIT
failed=0

for f in "${files[@]}"; do
  if ! tail -n 3 "$f" | grep -qx 'rollback;'; then
    echo "not ok - $f must end with 'rollback;'" >&2
    failed=1
    continue
  fi
  # Drop the final rollback, append the summary query, then roll back.
  sed '$d' "$f" | sed '/^rollback;$/d' > "$tmp"
  cat >> "$tmp" <<'SQL'
select '# planned ' || coalesce((select value::text from __tcache__ where label = 'plan' limit 1), '?')
  || ', ran ' || (select case when is_called then last_value else 0 end from __tresults___numb_seq)
  || ', failed ' || coalesce((select value::text from __tcache__ where label = 'failed' limit 1), '0') as tap;
rollback;
SQL

  echo "# $f"
  out="$(supabase db query --remote --yes --output-format json -f "$tmp" 2>&1)" || true
  # Parse the first JSON object; the CLI may print banners (e.g. update notices) around it.
  tap="$(printf '%s' "$out" | python3 -I -c '
import json, sys
s = sys.stdin.read()
i = s.find("{")
try:
    d, _ = json.JSONDecoder().raw_decode(s[i:]) if i >= 0 else ({}, 0)
except ValueError:
    d = {}
if d.get("rows"):
    print(d["rows"][0]["tap"])
else:
    print("not ok - query failed:", json.dumps(d.get("error") or s[-500:]))
')"
  echo "$tap"
  planned="$(printf '%s\n' "$tap" | sed -n 's/^# planned \([0-9?]*\), ran \([0-9]*\), failed \([0-9]*\)$/\1 \2 \3/p')"
  read -r p r x <<< "${planned:-? 0 1}"
  if [ "$x" != "0" ] || [ "$p" != "$r" ] || printf '%s\n' "$tap" | grep -q '^not ok'; then
    echo "not ok - $f"
    failed=1
  else
    echo "ok - $f"
  fi
done

exit $failed
