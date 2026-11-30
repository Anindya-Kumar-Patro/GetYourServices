# Plan

Source of truth for scope: `docs/SPEC.md` and `docs/sections/SECTION_<n>.md`. The full database schema (SQL), state-machine SQL and screen list are written in Section 2, as agreed on 2026-11-30.

## Architecture

```
apps/customer   Flutter, Android (iOS-ready)      customer app
apps/partner    Flutter, Android (iOS-ready)      partner app: owner, staff, later delivery mode
apps/admin      Flutter web → Cloudflare Pages    admin + support panel
apps/gallery    Flutter, Android + web            design-system gallery (never shipped)
packages/design_system   tokens, theme, components, motif, icons, fonts
packages/l10n            ARB (en, or, hi), ₹/Indian grouping, IST dates, mm↔in/cm
packages/core            config, logger (no PII), errors, Result, Supabase + connectivity providers
supabase/                migrations, seed, RLS tests, Edge Functions (Deno/TS)
```

- One Dart pub workspace (root `pubspec.yaml`); no melos.
- Flutter 3.50.1 / Dart 3.14. Material ships as the `material_ui` package (decoupled from the SDK). Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- State: Riverpod with code generation. Routing: go_router with typed routes and deep links. Models: freezed + json_serializable. Offline cache: drift (Section 2+).
- Backend: Supabase (Postgres, Auth email OTP, Storage, Realtime, Edge Functions). Free tier first; Pro checklist before launch.

## App IDs

| App | Android applicationId |
|---|---|
| Customer | `in.getyourservices.customer` (+ `.dev`, `.staging`) |
| Partner | `in.getyourservices.partner` (+ `.dev`, `.staging`) |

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
| 7 | App shells, icons, splash, local Supabase `app_config` | next |
| 8 | Impeccable audit/polish, taste checklist, review-animations, DESIGN.md, perf run on device | |

## Commands

```sh
dart pub get                                   # whole workspace, from repo root
flutter analyze                                # whole workspace
(cd packages/design_system && flutter test)    # tokens, contrast
(cd apps/gallery && flutter test)              # preview goldens
(cd apps/gallery && flutter test --update-goldens)   # re-render previews
```
