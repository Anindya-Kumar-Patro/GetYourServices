# Progress

## Section 1 — Foundation & design system (in progress)

### Done
- Tooling installed (Flutter 3.50.1, OrbStack, Supabase CLI 3.4.0, gh, Android SDK + `lowend_api35` / `pixel7_api35` emulators).
- Project at `~/Downloads/Project/GetYourServices`, pushed to github.com/Anindya-Kumar-Patro/GetYourServices (`main`).
- `CLAUDE.md`, `PRODUCT.md` (via `/impeccable init`), `docs/SPEC.md`, `docs/sections/SECTION_1.md`, living docs.
- Pub workspace: apps customer / partner / admin / gallery; packages core / design_system / l10n. `very_good_analysis` lints.
- Design tokens (colours, type, spacing, radius, motion) as ThemeExtensions with lerp; full Material 3 light/dark themes; bundled fonts.
- Contrast test: 88 checks, both themes, all passing.
- First components: AppButton, AppChip + FilterChipRow, StatusPill, ReadyDateBadge, PartnerCard, StatusTimeline, PressScale, IkatMotif, AppIcons (Lucide 300).
- Variation A picked; rendered in real Flutter: `docs/screens/section1/`.
- Impeccable critique (24/36) → home and order screens reworked: OrderCard, compact PartnerCard (row/portrait), PhotoPlaceholder, CategoryTile, SectionHeader; revised-date wording; dark chip.

- Step 5: full component set with every state — AppTextField, OtpField, MeasurementField, BodyDiagram, QuantityStepper, KgInput, ServicePriceRow/PriceListSection, RatingStars (display + input), ReviewCard, PhotoGrid, PhotoViewer, AreaPicker, LanguageSwitcher, AppBottomSheet, AppDialog, AppToast, EmptyState, ErrorState, OfflineBanner, Skeletons, SettingsTile/Group, AppBottomNav/AppNavScaffold (rail ≥600 dp), AppTopBar, AppIconButton, AppAvatar, FocusRing, InlineIcon.
- Gallery app (`apps/gallery`): 7 component pages + 2 screens, with theme, language (en/or/hi), text size (100/130/200%) and reduce-motion switches.
- Golden matrix: 7 pages × light/dark × en/or/hi × 100/200% = 84 goldens; a11y guideline tests (tap targets, labels) on every page; 21 behaviour tests (OTP paste/backspace, ranges, steppers, search, rating, viewer dismiss…). 210 tests green.

- Step 6: `packages/l10n` — 61 strings en/or/hi (ARB, generated code committed), `GysFormat` (₹ lakh grouping from paise, IST days/times, "Ready today/tomorrow/by …"), `Measurements` (mm ↔ in/cm). `packages/core` — `AppConfig` (validated `--dart-define`s), PII-safe `Log`, `AppFailure` + `Result`, Supabase and connectivity Riverpod providers. Gallery wired to both. 26 new tests (236 total).

- Step 7: `packages/shell` (splash → maintenance / force-update gates → language picker → home with bottom nav + offline banner, profile language switch); customer + partner apps on it with dev/staging/prod flavors; placeholder icons (adaptive + monochrome) and native splash (light + dark); admin placeholder; `supabase init`, `app_config` migration + RLS + pgTAP test. Analyzer: zero issues workspace-wide.

### Blocked
- Switched to Supabase cloud (2026-12-01): dev project `gys-dev` (`dkehjmdkydsdjxffzsgs`, Mumbai ap-south-1), no local stack. Linked; `app_config` migration pushed; pgTAP 12/12 via `tool/db_test.sh`; advisors clean; REST check: publishable key reads `app_config`, PATCH → 401. `.env.dev` written (git-ignored).
- Dev debug APKs build for customer and partner (after the AGP 9 `resValues` fix).
- Device run on a real phone (OnePlus CPH2649, Android 17, USB; the emulator needs ~12 GB and only ~4 GB is free): customer and partner dev debug APKs rebuilt against Mumbai, install and start; fresh install → splash → language picker (preselects English) → Continue → home with bottom nav, no offline/maintenance screen; partner the same with its own tabs.
- Debug-build launch times (`am start -W`, warm-ish JIT, not representative): customer 1.1–3.0 s, partner 1.6 s. The real cold-start measurement needs a profile/release build: step 8.
- Supabase CLI upgraded 3.4.0 → 3.5.0; re-checked link, migration list, push dry-run, `tool/db_test.sh` (pass + deliberate fail), advisors, api-keys: all unchanged.

### Next (after review)
- Steps 7–8: app shells + flavors + icons/splash, local Supabase `app_config`, CI, audits, DESIGN.md, device perf run.

### Known issues
- All Odia/Hindi text (ARB + gallery samples) is a machine draft: needs a native-speaker review.
- Pressed state isn't in the static goldens (it's a live press animation); try it in the gallery app.
- Goldens are macOS-rendered; CI must match (step 8).
- Impeccable's auto-hook is not active for this folder; detector runs manually.
