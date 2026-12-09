#!/usr/bin/env bash
# Screenshots of every golden-tested screen in dark mode at 200 % text, for
# the end-of-section design audit. Goldens are not compared or changed.
#   tool/audit_shots.sh partner   -> build/audit/partner/*.png
set -uo pipefail
app="${1:?usage: tool/audit_shots.sh <app folder under apps/>}"
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/build/audit/$app"
rm -rf "$out"
cd "$root/apps/$app" || exit 1
# Some tests tap things that 200 % text pushes off screen; their failures are
# expected here, the screenshots before them are what matter.
flutter test --dart-define=AUDIT_SHOTS="$out" --reporter=failures-only >/dev/null 2>&1
ls "$out" | wc -l | xargs echo "screenshots in $out:"
