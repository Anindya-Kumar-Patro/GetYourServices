# Plan

Source of truth for scope: `docs/SPEC.md` and `docs/sections/SECTION_<n>.md`. The full database schema (SQL), state-machine SQL and screen list are written in Section 2, as agreed on 2026-11-30.

## Architecture

```
apps/customer   Flutter, Android (iOS-ready) + web /app/   the one Dwaartak app: customer and shop modes (switch in Profile)
apps/admin      Flutter web → GitHub Pages /admin/  admin + support panel
apps/gallery    Flutter, Android + web            design-system gallery (never shipped)
packages/design_system   tokens, theme, components, motif, icons, fonts
packages/l10n            ARB (en, or, hi), ₹/Indian grouping, IST dates, mm↔in/cm
packages/core            config, logger (no PII), errors, Result, Supabase + connectivity providers
packages/shell           startup, sign-in, modes, tabs, Profile, chat, notifications, push
packages/shop            shop mode: requests, counter, shop setup, staff (was apps/partner until 2026-12-21)
supabase/                migrations, seed, RLS tests, Edge Functions (Deno/TS)
```

- One Dart pub workspace (root `pubspec.yaml`); no melos.
- Flutter 3.50.1 / Dart 3.14. Material ships as the `material_ui` package (decoupled from the SDK). Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- State: Riverpod with code generation. Routing: go_router with typed routes and deep links. Models: freezed + json_serializable. Offline cache: drift (Section 2+).
- Backend: Supabase (Postgres, Auth email OTP, Storage, Realtime, Edge Functions). Free tier first; Pro checklist before launch.

## App IDs

| App | Android applicationId |
|---|---|
| Dwaartak (customers and shops, one app since 2026-12-21) | `in.dwaartak.app` (+ `.dev`, `.staging`) |
| ~~Dwaartak Pro~~ retired, never uploaded | ~~`in.dwaartak.pro`~~ |

Permanent once uploaded to Play. They can still change before the first upload.

## Section 1 steps

| # | Step | Status |
|---|---|---|
| 0 | Project folder, git, CLAUDE.md, living docs | done |
| 1 | PRODUCT.md via `/impeccable init` | done |
| 2 | Workspace, lints (very_good_analysis) | done · flavors, pre-commit hook, CI pending |
| 3 | Tokens, themes, bundled fonts, contrast test | done |
| 4 | Variation pick + real Flutter render | done (A chosen) — **waiting for review** |
| 5 | Full component set with all states + golden matrix | done |
| 6 | l10n + core packages | done |
| 7 | App shells, icons, splash, Supabase `app_config` | done (cloud push + pgTAP run + APKs pending) |
| 8 | CI, Impeccable audit/polish, taste checklist, review-animations, DESIGN.md, perf run on device | done · CI green |

Section 2 steps: `docs/sections/SECTION_2.md` (all 12 done, pending review).

## Commands

```sh
dart pub get                                   # whole workspace, from repo root
flutter analyze                                # whole workspace (expect zero issues)
for d in packages/* apps/gallery apps/customer apps/admin; do (cd $d && flutter test); done
# CI runs the tests on a macOS runner, exact (Linux text anti-aliasing differs 0.6-6 %)
dart format --set-exit-if-changed --output=none .   # CI fails on unformatted code
git config core.hooksPath .githooks                  # once per clone: pre-commit format + analyze

# Design audit: every golden-tested screen in dark mode at 200 % text (goldens untouched)
tool/audit_shots.sh packages/shop    # -> build/audit/shop/*.png (also: apps/customer, apps/admin, apps/gallery)

# Frame timings on a connected phone (profile mode)
(cd apps/gallery && flutter drive --profile --no-dds -d <device> \
  --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart)
# -> apps/gallery/build/integration_response_data.json

# Goldens
(cd apps/gallery && flutter test --update-goldens)          # gallery + previews
(cd packages/shell && flutter test --update-goldens)         # splash, picker, gates
# Sharper 2x review copies (git-ignored test/review/):
(cd apps/gallery && flutter test test/gallery_matrix_test.dart --update-goldens \
  --dart-define=GOLDEN_DPR=2 --dart-define=GOLDEN_DIR=review --plain-name gallery)

# Strings: edit packages/l10n/lib/l10n/*.arb, then
(cd packages/l10n && flutter gen-l10n)

# Backend: Supabase cloud, dev project dkehjmdkydsdjxffzsgs (no local Docker stack)
supabase login                     # once per machine
supabase link --project-ref dkehjmdkydsdjxffzsgs
supabase migration new <name>      # write SQL in supabase/migrations/
supabase db push --remote          # apply new migrations to the linked dev project (CLI 3.x defaults to local)
tool/db_test.sh [-v] [file]        # pgTAP tests in supabase/tests/database, no Docker (each rolls back); prints failing assertions
PRELOAD=supabase/migrations/<new>.sql tool/db_test.sh   # test a migration before pushing it
ADMIN_EMAIL=... tool/grant_admin.sh  # the only way to make an admin (MFA still required)
# supabase migration new <name> </dev/null   (it reads SQL from stdin when piped)
supabase db advisors --remote      # security + performance lints
# Dashboard > Project Settings > API: URL + publishable key -> .env.dev (git-ignored)

# Edge Functions (WhatsApp code sender)
deno test supabase/functions/                     # all Edge Function tests
supabase functions deploy whatsapp-otp --use-api --no-verify-jwt --yes
supabase functions deploy staff-sign-in --use-api --no-verify-jwt --remote=<ref> --yes   # caller isn't signed in yet
# purge-staff-ids: deploy WITH JWT checks and schedule it with the storage clean-up (not yet)
# Auth settings: edit supabase/config.jsonc, then
supabase config diff && supabase config push --yes   # secrets come from supabase/.env (git-ignored)
# Dev sign-in: +91 90000 00001..9 with DEV_TEST_OTP from supabase/.env (who is who: top of supabase/seed/dev_seed.sql)
tool/seed_dev.sh                   # dev-only sample data for every role; re-runnable (resets it)
python3 tool/dev_roles_check.py    # signs in as each test account via the real API and prints what it can see

# Run an app (customer or partner) on the phone
cp .env.example .env.dev           # fill SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY, APP_FLAVOR=dev
cd apps/customer && flutter run --flavor dev --dart-define-from-file=../../.env.dev
flutter build apk --flavor dev --debug --dart-define-from-file=../../.env.dev

# Placeholder icons/splash (until the real logo)
(cd packages/design_system && flutter test test/tool/brand_assets_test.dart --dart-define=RENDER_BRAND=true)
(cd apps/customer && dart run flutter_launcher_icons && dart run flutter_native_splash:create)
```
