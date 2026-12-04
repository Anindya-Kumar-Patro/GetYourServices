# Progress

## Section 2 — Database, security and sign-in (in progress)

### Done
- Step 0 (2026-12-04): plan `docs/sections/SECTION_2.md`, schema design `docs/SCHEMA.md`. **Waiting for approval.**
- Step 0 approved (2026-12-04).
- Step 1: renamed to **DwaarTak** / **DwaarTak Pro**: Android `applicationId` + namespace `in.dwaartak.app` / `in.dwaartak.pro` (gallery `in.dwaartak.gallery`), iOS bundle ids, launcher names per flavor, wordmark, docs. Dev APKs build and report the new ids/labels; 5 splash goldens regenerated (wordmark text); all tests green, analyzer clean. Repo and folder keep the old name.
- Scaling decisions (2026-12-04, user approved): any number of languages without schema changes (translated names as jsonb with English fallback), states > cities > areas with per-city order prefix, admin-managed service categories, in-app account deletion, DPDP consent records; tickets / ledger / invoices / hand-offs / notification queue moved to their feature sections; runner role kept without screens.
- Step 2 (foundation) pushed to dev: `private` schema; `languages`, `states`, `cities`, `areas` (42 BBS areas, names TODO(l10n-review)); `profiles` + auth triggers (verified phone mirrored in E.164, not user-writable); `platform_admins` (admin only with MFA/aal2); `audit_log`; `consents` (append-only); timer settings in `app_config`. pgTAP 67/67; advisors clean (merged two read policies after the first run). `tool/db_test.sh` now prints every failing assertion and can test unpushed migrations (`PRELOAD`); fixtures in `supabase/tests/database/_helpers.sql`; `tool/grant_admin.sh`.
- Step 3 (shops and people) pushed to dev: admin-managed `service_categories` (6 seeded), `partners` (public profile; status/badge/metrics columns not writable by shops), `partner_private` (UPI/GST/Udyam, owner only), categories, hours (no overlaps, lunch breaks allowed), holidays, `partner_members` (owner/manager/staff/runner, 3 toggles, `EMP-nn`, one active owner), invites (8-character one-time code + must match the invitee's verified mobile), documents, `commission_rates` (8-12 %, default 10 %), `partner_agreements` (re-accept after a rise). `private.has_shop_permission()` encodes the roles table. RPCs: create/submit shop, agreement, invites, members, leave; admin status/commission/badge/ownership/documents (MFA + reason + audit). Live-shop rename → admin review; withdrawing the women-tailors declaration drops the badge. Found and fixed: `is_super_admin()` returned null without MFA, which let one admin RPC through (tests now pin it). pgTAP 151/151, advisors 0.
- Step 4 (what shops sell) pushed to dev: `measurement_templates` (5, validated fields in mm, translated labels) and `garment_types` (21 across 5 categories), both admin-managed; `services` (category must be one the shop offers, flow allowed by the category, garment type in that category, quote-only = no price, price change bumps `version`, deactivate never delete, writes need `edit_prices`); `capacity_overrides` (per service or whole shop, `edit_hours`); `catalogue_items` (stock categories only, photos only from the shop's folder, optional per-item hold/token rule). pgTAP 183/183, advisors 0.
- Step 5 (customers) pushed to dev: `family_members` (one "self" per customer), `measurement_sets` (whole mm, checked against the template: known keys, required present, in range; never edited, each change a new version, no forks), `measurement_shares` (per person per shop, revoke = immediate loss of access, re-share is a new row). Shops read only shared people, record new versions only in their own name; runners and admins see no measurements. pgTAP 216/216, advisors 0.
- Step 6 (orders) pushed to dev: `orders` (code `BBS-YYMM-NNNN` per city/month, customer-name snapshot, frozen commission rate), `order_items` (price and service version frozen), `quotes` (24 h, versions, superseded), `order_events` (append-only, actor + EMP code), `order_media`. Apps can only SELECT these tables: every change is an RPC checked against `private.order_transitions` (flows A/B/C, actor customer/shop/system/admin/internal). Opening-hours clock (lunch breaks, closed days, holidays), earliest ready date from per-service capacity and one-day overrides, customer may only pick later (earlier = express). Quotes (change/accept/decline), quick-job receipt with the 15 % approval rule, delivery with payment, ready-date revision (reason, counted), owner undo of a staff move within 30 min, catalogue holds (no-payment: shop confirms; token: shop's UPI shown to the customer, shop marks received; held until the slot ends), customer phone only for allowed staff and until 7 days after the order. pgTAP 294/294, advisors 0.
- Step 7 pushed to dev: `reviews` (completed orders only, once, within 30 days, first name shown, own photos only; one public reply by owner/manager; shop can flag, admin hides with reason + audit), `analytics_events` (spec event names only; props allow-listed keys, short values, no digit runs, so no free text or phone numbers), account deletion (`request_account_deletion`: blocked with a reason while orders are open or the person owns a shop; 24 h grace, cancellable; the timer job deletes the auth user, cascading personal data; orders and reviews stay, anonymised). pgTAP 327/327, advisors 0.
- Step 8 pushed to dev: `pg_cron` jobs `dwaartak-timers` (every 5 min: expire unanswered requests and no-payment holds, expire quotes, release unpaid tokens and uncollected reservations, auto-complete delivered after 72 h and collected stock, quick-job no-show a day after the slot, process account deletions) and `dwaartak-metrics` (02:30 IST: reply rate and median reply time over 30 days, on-time % over 90 days against the original promised date, rating average/count; hidden under 5 data points). Every timer move goes through the transition rules as "system". pgTAP 337/337, advisors 0.
- Step 9 pushed to dev: storage buckets `work-photos` (public, 5 MB, images), `order-media` (private, 8 MB), `partner-docs` (private, 10 MB, images + PDF), `review-photos` (public, 5 MB); every path starts with the owning id and the policies reuse the database permission checks (shop editors, order participants, owner/admin, the reviewer). No overwrites. First scheduled timer run on dev succeeded. pgTAP 356/356, advisors 0.
- Step 10 (sign-in): login by mobile + WhatsApp code (user decision; the free email sender cannot send codes). Edge Function `whatsapp-otp` (signed hook, Meta authentication template, no PII in logs; 5 Deno tests) deployed to dev; auth config aligned with dev and pushed (phone provider + hook, 6-digit codes, test numbers with the code in git-ignored `supabase/.env`); live check: test number signs in, wrong code refused, real numbers get "not available yet". Apps: sign-in (number → code, resend after 60 s, change number), first-time setup (name, area, WhatsApp-updates consent; terms/privacy/WhatsApp consents recorded), partner "Join your shop" with invite code, Profile log out + delete account (blocked reasons, 24 h, keep my account). `AuthRepository` / `AccountRepository` + fakes in `gys_core`. 18 new widget tests + 6 core tests; inputs goldens regenerated for the reworded phone/code strings. Not yet run on a phone (none connected).
- Step 11: dev sample data `supabase/seed/dev_seed.sql` loaded by `tool/seed_dev.sh` (refuses any project but dev; re-runnable with fixed ids): 10 live shops in Patia / Saheed Nagar / Nayapalli (hours with lunch breaks, a holiday, 3 commission rates, 3 women-tailors badges, token and no-payment hold rules), 50 services + 4 shop-named ones, 7 handloom items, 24 orders covering 21 statuses (incl. holds and a token), 4 reviews; metrics refreshed. Demo logins: +91 90000 00001 customer "Asha Demo" (9 orders), …02 owner of Maa Tarini Tailors, …03 its staff EMP-02; code = `DEV_TEST_OTP` in `supabase/.env`. Verified through the live API. DB tests made robust to shared dev data (scoped to their own rows; code numbers relative to the month's counter). CI runs the Edge Function's Deno tests.
- Decisions recorded: roles/permissions, commission, WhatsApp OTP, timers, capacity and ready dates, reply rate, catalogue holds/tokens, app name DwaarTak.

### Next
- After approval: step 1 (rename to DwaarTak), then migrations step by step.
- Areas list `docs/seed/areas_draft.md` needs your check before step 2 seeds it.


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

- Step 8 (2026-12-03, done):
  - CI: `.github/workflows/ci.yml`: format/analyze/l10n on Linux, all tests (goldens exact) on macOS, release split-per-ABI dev APKs on Linux as artifacts. Secrets set. First run: goldens failed on Linux (0.6–6.2 %), so tests moved to macOS. **CI green** on run 47150657470 (checks 1.5 min, 332 tests exact on macOS 7 min, dev APKs 6 min).
  - Pre-commit hook `.githooks/pre-commit` (enabled locally).
  - `packages/test_support`: tolerance-aware golden comparator (exact locally) + tests.
  - Impeccable audit 16/20 (Good) → all findings fixed: Back on other tabs returns Home; SettingsTile 200 % layout; `PressScale` crash after fling; landscape width cap (`AppSpacing.contentMaxWidth`); raw durations → `AppMotion`. Report: `.impeccable/audit/`.
  - New tests: screen sizes ×2 text scales (10), RTL Directionality (7), SettingsTile layout (2), Back (1), PressScale (1), comparator (4). Total 331 tests green; analyzer zero issues; goldens exact locally.
  - `DESIGN.md` + `.impeccable/design.json` (North Star "The Handloom Boutique").
  - Taste-skill checklist applied by hand (web scripts don't run on Flutter): passes.
  - Profile run on the user's phone (OnePlus CPH2649): scroll p99 build 2.2 ms / raster 4.5 ms, 1 of 9,931 frames over budget; theme switch 1/296; language switch 5/296. `docs/perf/`.
  - OrbStack uninstalled.
  - `/review-animations`: 8 findings (OTP keyboard motion, weak micro curve, chip timing, dead AnimatedPadding, pure-fade icon swap, dialog curve, non-interruptible viewer drag, flick dismissal) all fixed; table in DECISIONS.md. 332 tests green.

### Step 7b · Supabase cloud and phone run
- Switched to Supabase cloud (2026-12-01): dev project `gys-dev` (`dkehjmdkydsdjxffzsgs`, Mumbai ap-south-1), no local stack. Linked; `app_config` migration pushed; pgTAP 12/12 via `tool/db_test.sh`; advisors clean; REST check: publishable key reads `app_config`, PATCH → 401. `.env.dev` written (git-ignored).
- Dev debug APKs build for customer and partner (after the AGP 9 `resValues` fix).
- Device run on a real phone (OnePlus CPH2649, Android 17, USB; the emulator needs ~12 GB and only ~4 GB is free): customer and partner dev debug APKs rebuilt against Mumbai, install and start; fresh install → splash → language picker (preselects English) → Continue → home with bottom nav, no offline/maintenance screen; partner the same with its own tabs.
- Debug-build launch times (`am start -W`, warm-ish JIT, not representative): customer 1.1–3.0 s, partner 1.6 s. The real cold-start measurement needs a profile/release build: step 8.
- Supabase CLI upgraded 3.4.0 → 3.5.0; re-checked link, migration list, push dry-run, `tool/db_test.sh` (pass + deliberate fail), advisors, api-keys: all unchanged.

### Next
- **Section 1 is done, pending your review.** Still owed: the low-end emulator perf run (needs ~12 GB free disk) and the native-speaker review of Odia/Hindi.
- Do not start Section 2 until you say so (answers recorded; two small confirmations and app names open).

### Section 2 answers (2026-12-03)
Recorded in `docs/DECISIONS.md` ("Section 2 decisions", including the roles and permissions model) and `docs/SPEC.md`. Area list draft: `docs/seed/areas_draft.md` (to review).

Still open before Section 2 starts:
- Timers: which clock each of the three timers uses (explained to user 2026-12-04).

### Known issues
- All Odia/Hindi text (ARB + gallery samples) is a machine draft: needs a native-speaker review.
- Pressed state isn't in the static goldens (it's a live press animation); try it in the gallery app.
- Goldens are macOS-rendered; CI runs them on a macOS runner (exact).
- Impeccable's auto-hook is not active for this folder; detector runs manually.
