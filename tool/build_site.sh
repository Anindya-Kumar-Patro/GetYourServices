#!/usr/bin/env bash
# Builds the whole website into apps/website/public, ready for static hosting (Cloudflare Pages):
#   /          front page (English), /or/ Odia, /hi/ Hindi   (apps/website: node build.mjs)
#   /app/      Dwaartak (Flutter web): customer and shop modes; ?mode=shop opens shop mode
#   /pro/      old shop-app address: forwards to /app/?mode=shop
#   /admin/    admin website (Flutter web; email + password + authenticator)
# Usage: tool/build_site.sh [env file, default .env.dev]
#   BASE_PATH=/GetYourServices/ tool/build_site.sh   when the site is served under a sub-path (GitHub Pages)
# The env file holds only public values (Supabase URL + publishable key, flavor); never a secret key.
set -euo pipefail
cd "$(dirname "$0")/.."
ENV_FILE="${1:-.env.dev}"
BASE_PATH="${BASE_PATH:-/}"   # must start and end with /
[ -f "$ENV_FILE" ] || { echo "missing $ENV_FILE (copy .env.example)"; exit 1; }
if grep -qiE 'service_role|sb_secret_' "$ENV_FILE"; then echo "refusing: $ENV_FILE holds a secret key"; exit 1; fi

OUT=apps/website/public
node apps/website/build.mjs

build_app() { # app dir, base path
  (cd "apps/$1" && flutter build web --release --base-href "${BASE_PATH}$2/" --dart-define-from-file="../../$ENV_FILE" --no-wasm-dry-run)
  rm -rf "${OUT:?}/$2" && mkdir -p "$OUT/$2" && cp -R "apps/$1/build/web/." "$OUT/$2/"
  # Source maps and the debug-only symbols stay out of the public site.
  find "$OUT/$2" -name '*.map' -delete
}
build_app customer app
build_app admin admin

# GitHub Pages: serve files as they are (no Jekyll). Cloudflare Pages: the apps route
# everything under their base to their index.html.
touch "$OUT/.nojekyll"
cat > "$OUT/_redirects" <<'R'
/app/*  /app/index.html  200
/pro/*  /app/?mode=shop  301
/admin/*  /admin/index.html  200
R
# GitHub Pages has no redirects: a page at /pro/ forwards old links and bookmarks.
rm -rf "${OUT:?}/pro" && mkdir -p "$OUT/pro"
cat > "$OUT/pro/index.html" <<H
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Dwaartak</title><meta name="robots" content="noindex">
<meta http-equiv="refresh" content="0; url=${BASE_PATH}app/?mode=shop">
<script>location.replace("${BASE_PATH}app/?mode=shop" + location.hash)</script></head>
<body><a href="${BASE_PATH}app/?mode=shop">Dwaartak</a></body></html>
H
echo "site ready in $OUT ($(du -sh "$OUT" | cut -f1))"
