#!/usr/bin/env bash
# Screenshots of every golden-tested screen in dark mode at 200 % text, for
# the end-of-section design audit. Goldens are not compared or changed.
#   tool/audit_shots.sh apps/customer    -> build/audit/customer/*.png
#   tool/audit_shots.sh packages/shop    -> build/audit/shop/*.png
set -uo pipefail
dir="${1:?usage: tool/audit_shots.sh <app or package folder, e.g. packages/shop>}"
app="$(basename "$dir")"
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/build/audit/$app"
rm -rf "$out"
cd "$root/$dir" || exit 1
# Some tests tap things that 200 % text pushes off screen; their failures are
# expected here, the screenshots before them are what matter.
flutter test --dart-define=AUDIT_SHOTS="$out" --reporter=failures-only >/dev/null 2>&1
ls "$out" | wc -l | xargs echo "screenshots in $out:"
