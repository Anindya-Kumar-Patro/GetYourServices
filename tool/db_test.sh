#!/usr/bin/env bash
# Runs pgTAP files in supabase/tests/database against the linked cloud project,
# without Docker. `supabase test db --remote` needs Docker for pg_prove, so each
# file is sent through `supabase db query --remote`, which returns only the last
# result set. To still see every TAP line, the file is rewritten on the way:
#   - a temp table `_tap` is created right after the pgtap extension line,
#   - every statement starting with `select ` at column 0 becomes
#     `insert into _tap(line) select ...` (all pgTAP calls return text),
#   - the final `rollback;` is replaced by one query that returns all lines.
# Convention in test files: lowercase `select ` at column 0 is for pgTAP calls
# only. Fixtures use insert/update/do blocks, or uppercase `SELECT`.
# Each file still rolls back: nothing persists in the database.
#
# Shared fixtures in supabase/tests/database/_helpers.sql are inlined into
# every file (schema `tests`: create_user, login_as, as_anon, logout).
#
# Usage: tool/db_test.sh [-v] [test-file ...]   (default: all *.test.sql)
#   -v  print every TAP line, not only failures and the summary
#   PRELOAD="a.sql b.sql" tool/db_test.sh   runs not-yet-pushed migrations
#       inside the same rolled-back transaction first (test before push)
set -euo pipefail
cd "$(dirname "$0")/.."

verbose=0
if [ "${1:-}" = "-v" ]; then verbose=1; shift; fi
files=("$@")
if [ ${#files[@]} -eq 0 ]; then
  files=(supabase/tests/database/*.test.sql)
fi

tmp="$(mktemp -t gys_dbtest.XXXXXX)"
trap 'rm -f "$tmp"' EXIT
failed=0

for f in "${files[@]}"; do
  if ! PRELOAD="${PRELOAD:-}" python3 -I - "$f" "$tmp" <<'PY'
import os, re, sys
src, dst = sys.argv[1], sys.argv[2]
helpers_path = "supabase/tests/database/_helpers.sql"
helpers = open(helpers_path).read() if os.path.exists(helpers_path) else ""
preload = "".join(open(p).read() + "\n" for p in os.environ.get("PRELOAD", "").split())
lines = open(src).read().rstrip().split("\n")
if lines[-1].strip() != "rollback;":
    sys.exit(f"{src} must end with 'rollback;'")
lines = lines[:-1]
out, injected = [], False
for l in lines:
    if l.startswith("select "):
        l = "insert into _tap(line) " + l
    out.append(l)
    if not injected and re.search(r"create extension .*pgtap", l):
        out.append("create temp table _tap (n bigint generated always as identity, line text);")
        out.append("grant insert, select on _tap to public;")
        out.append(preload)
        out.append(helpers)
        injected = True
if not injected:
    sys.exit(f"{src}: no 'create extension ... pgtap' line")
out.append("SELECT string_agg(line, E'\\n' order by n) as tap from _tap;")
out.append("rollback;")
open(dst, "w").write("\n".join(out) + "\n")
PY
  then
    echo "not ok - $f"
    failed=1
    continue
  fi

  echo "# $f"
  out="$(supabase db query --remote --yes --output-format json -f "$tmp" 2>&1)" || true
  # Parse the first JSON object; the CLI may print banners around it.
  tap="$(printf '%s' "$out" | python3 -I -c '
import json, sys
s = sys.stdin.read()
i = s.find("{")
try:
    d, _ = json.JSONDecoder().raw_decode(s[i:]) if i >= 0 else ({}, 0)
except ValueError:
    d = {}
if d.get("rows") and d["rows"][0].get("tap"):
    print(d["rows"][0]["tap"])
else:
    print("not ok - query failed:", json.dumps(d.get("error") or s[-800:]))
')"
  if [ $verbose -eq 1 ]; then
    printf '%s\n' "$tap"
  else
    printf '%s\n' "$tap" | grep -E '^(not ok|#|1\.\.)' | grep -v '^# ctx:' || true
  fi
  planned="$(printf '%s\n' "$tap" | sed -n 's/^1\.\.\([0-9]*\)$/\1/p' | head -1)"
  ran="$(printf '%s\n' "$tap" | grep -cE '^(ok|not ok) [0-9]+' || true)"
  if printf '%s\n' "$tap" | grep -q '^not ok' || [ -z "$planned" ] || [ "$planned" != "$ran" ]; then
    echo "not ok - $f (planned ${planned:-?}, ran $ran)"
    failed=1
  else
    echo "ok - $f ($ran tests)"
  fi
done

exit $failed
