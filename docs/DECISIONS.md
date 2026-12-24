# Decisions

Every non-obvious decision, why, and every skill-vs-brief conflict. Newest at the bottom.

## 2026-11-30 · Section 1

### Project & tooling
- **Pub workspaces, not melos.** Built into Dart 3.6+; one lockfile, no extra tool.
- **Material is the `material_ui` package.** Flutter 3.50 decoupled Material (and Cupertino) from the SDK. All code imports `package:material_ui/material_ui.dart`. `CupertinoPageTransitionsBuilder` is not available without `cupertino_ui`, so the iOS page transition is left at default until iOS is in scope.
- **Lints: `very_good_analysis` ^11.0.0** (maintained by Very Good Ventures, current). Two rules off: `public_member_api_docs` (noise in app code) and `lines_longer_than_80_chars` (formatter handles width). Strict casts/inference/raw types on.
- **Dart 3.14 constructor syntax.** The analyzer prefers `const new(...)` over repeating the class name; adopted via `dart fix`.
- **`AppMotion.of` stays a static method** with a lint suppression: matches the Flutter `X.of(context)` convention.
- **Package IDs** `in.getyourservices.customer` / `.partner`. Default chosen; user may change before first Play upload. The Kotlin `namespace` stays `in.getyourservices.gys_*` (code package, not user-visible).

### Dependencies
| Package | Version | Why | Last publish |
|---|---|---|---|
| material_ui | ^1.11.1 | Official Material library (decoupled from SDK) | current |
| lucide_icons_flutter | ^4.0.5 | One outline icon set with stroke weights; 160/160 pub points | 2026-11-27 |
| very_good_analysis | ^11.0.0 | Strict lint set | current |

- **Lucide over Phosphor.** `phosphor_flutter` was last published 2024-05-10 (stale, 55/160 points). Lucide offers weights 100–600; **weight 300** renders closest to the brief's 1.75 px stroke at 20–24 dp (400 = Lucide's standard 2 px). All icons go through `AppIcons`, so the weight is one import to change. TODO: call `LucideIcons.forceCompileTimeTreeShaking()` in each app's `main()` so unused weights are stripped.

### Colour
- Light values kept exactly as the brief. Recomputed every stated ratio: all match.
- **Found failing pair:** `accentText #8A6420` on `accentSoft #F3E7CF` = 4.37 : 1. Rule: text on `accentSoft` is always `ink` (14 : 1) with a gold icon. A test asserts this pair stays unused-and-failing so nobody "fixes" it by accident.
- **Derived values** (all verified in `contrast_test.dart`, 88 checks, both themes):
  - Light soft tints = status at 10% over white: infoSoft `#E9EBEE`, successSoft `#EAF0ED`, warningSoft `#F4EEE6`, errorSoft `#F8E9E8`.
  - Dark ink3 `#8C847B` (5.06 : 1 on bg).
  - Dark status colours picked by hand, not by mixing with white (mixing made them grey and they failed on their soft tints at ~4.4): info `#9DB0D8`, success `#7DC2A0`, warning `#E2B25E`, error `#F2968C`. Soft tints = 14% over dark surface.
  - Dark primarySoft `#3F2E2D`, accentSoft `#392F23`; dark accentText = accent `#D9B26A` (usable as text in dark per brief).
- **Variation A · Maroon-forward** chosen by the user. Maroon: primary button, active tab, selected chip, category icons on primarySoft circles, links, ready-date badge.
- **No Material Dynamic Color.** Impeccable's Android guidance suggests wallpaper-derived colour; the brief pins the palette, and the brief wins on colour.

### Typography
- **Fonts bundled** as variable TTFs from google/fonts (OFL licences shipped alongside): Fraunces, Plus Jakarta Sans, Noto Sans Oriya, Noto Sans Devanagari. ~1.8 MB total; subsetting deferred to the performance pass.
- Variable weights are set with both `fontWeight` and `FontVariation('wght')`; Fraunces also gets `opsz` = font size, `SOFT` 50, `WONK` 0.
- `fontFamilyFallback` = [Jakarta, Oriya, Devanagari] on every style, so mixed-script strings render per run.
- Odia/Hindi locales use their Noto face for every role, line height ×1.2, +1 sp on bodySm and caption, no letter-spacing or uppercase on overline.
- **Skill conflict (logged):** Impeccable lists Fraunces, Plus Jakarta Sans and "ivory + serif display" as over-used AI defaults. Its own rule is that a brief-pinned world wins, and the user's brief pins them. Mitigation: draw on the full textile range (stepped ikat lozenges, Bomkai temple border, kansa gold) rather than a generic cream-and-serif rendition.

### Motion (web skill → Flutter translations)
| Web (skills) | Flutter |
|---|---|
| `cubic-bezier(0.2,0,0,1)` | `Cubic(0.2, 0, 0, 1)` |
| `cubic-bezier(0.32,0.72,0,1)` drawer curve | `Cubic(0.32, 0.72, 0, 1)` |
| CSS custom properties | `ThemeExtension` tokens with `lerp` |
| `:hover` | none on mobile; `:active` → `PressScale` (0.97, micro) |
| `prefers-reduced-motion` | `MediaQuery.disableAnimationsOf` → `AppMotion.of(context).reduced` → zero durations |

- Press scale applies on press and releases at 80% of the press duration (exits faster than entrances).
- Page transitions: `PredictiveBackPageTransitionsBuilder` on Android for now; shared-axis / fade-through land with the routing work.

### Impeccable process
- `PRODUCT.md` written via `/impeccable init` after a 3-question interview (no real shops/photos yet; a designer is making the logo; Android conventions now, iOS later). Platform recorded as `android`.
- **DESIGN.md timing:** Impeccable writes DESIGN.md at the end of a build from what was built (its documenter agent). The brief's DoD lists it; it will be delivered at the end of Section 1.
- Impeccable's auto-hook is installed for `~/Downloads`, not this project, so detector runs are manual here.

### Placeholders
- Preview copy lives in `apps/gallery/lib/preview/fixtures.dart` until `packages/l10n` lands; Odia is a machine draft marked TODO(l10n-review). Shop names are explicitly "Sample"/"ନମୁନା".
- Partner-card photo placeholder: ikat motif at 9% plus a captioned pill (caption never sits on the motif's lines).

### Resolved at the step-4 review
- **Snackbar, not a top toast** (user confirmed 2026-11-30). The brief asked for a top toast; Android/Material guidance puts transient feedback in a bottom snackbar above the navigation bar. The component keeps the API name `AppToast` but renders a floating Material snackbar.
- **Skills installed into the project** (user confirmed): taste-skill, Emil Kowalski skills, Supabase skills, Impeccable. Installed folders are git-ignored; `skills-lock.json` is committed. The gamedev skills stay only in `~/Downloads`.

### Impeccable critique of home + order previews (2026-11-30)
Score 24/36 (Acceptable). User priority: live order first; scope: all issues; heading: place-led.
- **Live order first on home.** New `OrderCard` (item · shop, status pill, step track = real progress through the state machine, ready date) sits directly under the area picker.
- **Compare, don't scroll.** `PartnerCard` now has `row` (3–4 shops per screen) and `portrait` (carousel) layouts; price and ready date always together. The 16:9 hero card is gone from lists; the big photo belongs to the partner profile.
- **No CTA on list cards.** Booking happens on the shop profile, which holds the one maroon action. Keeps the one-maroon-action rule true with many shops.
- **Quiet placeholder.** New `PhotoPlaceholder` (sunken tile + image glyph). The ikat motif is reserved for empty states, splash/onboarding and the profile header.
- **Place-led heading** "Clothes care near you"; filter chips moved off home (they belong to search results).
- **Category tiles carry the price promise** (`CategoryTile`: icon, label, "from ₹350"), horizontally scrollable.
- **Less maroon up top:** area pin is ink2, not maroon.
- **Dark selected chip** is rose-tinted (`primarySoft` + `primary` text) instead of a solid light-pink fill; light keeps solid maroon.
- **Order screen:** item name in display type, order code in small tabular sans; revised badge appends the word "revised" (never colour-only); shop avatar + Call + WhatsApp icon buttons; one secondary "Get help with this order".
- Image tiles in cards use radius md (14), not lg (20): at 96 dp wide, lg looks blobby. lg stays for large images and sheets.

### Step 5 · full component set (2026-11-30)
- **Labels above inputs, not floating.** A floating label shrinks to caption size, too small for Odia matras and for many of our users. Errors carry an icon (not colour-only) and are a live region.
- **OtpField = one invisible TextField over six drawn boxes.** Platform paste, caret and backspace come for free; a formatter keeps digits only (so "12 34 56" and "Your code is 123456" both work); `autofillHints: []` turns SMS autofill off as the brief asks. Digits use Jakarta tabular figures: Fraunces' old-style numerals read as decoration, and a code must be read exactly.
- **MeasurementField is unit-agnostic.** The caller converts mm ↔ in/cm (l10n package, step 6) and passes the range in display units. Out-of-range is flagged, not blocked: bodies vary.
- **BodyDiagram is a tailor's dress form**, not a human figure: fits the trade, avoids body-shape representation questions. Static placeholder for Section 1, as the brief allows.
- **Stars are painted**, not a font glyph: exact half stars, kansa gold fill (decorative), the number is always in text or the semantic label.
- **PhotoViewer is always dark** (own `AppTheme.dark`) in both themes; drag-down dismiss wins the gesture arena over pinch (18 dp vs 36 dp slop); paging and dismiss are disabled while zoomed.
- **AppToast = bottom floating snackbar** (agreed earlier). 4 s, 7 s with an action. Icon differs per tone, not colour alone (snackbars are inverted, so tone colour would fail contrast).
- **AppDialog only for protected-focus confirmations** (cancel order, delete measurements); everything else is a sheet or inline. Actions stack on overflow.
- **Skeletons pulse from one shared controller** (one ticker per loading region), colour only, `RepaintBoundary`; stop with reduced motion.
- **AppBottomNav caps label scaling at 1.5× and grows the bar** rather than clipping; `AppNavScaffold` switches to a NavigationRail at 600 dp (Material compact/medium boundary).
- **AppTopBar** is a custom large-title sliver: Fraunces h1 expanded, h3 collapsed, cross-fading around the midpoint so the title never shows twice; a hairline fades in as it collapses. Allows two lines once text is large.
- **FocusRing**: a 2 dp maroon ring 4 dp outside the control, only in keyboard/switch-access highlight mode, overlaid so layout never shifts. Translation of the skills' `:focus-visible` rule.
- **InlineIcon** scales icons that sit in a line of text with the text scale, capped at 1.6×.
- **Golden matrix at 1× density** (84 images, ~13 MB) to keep the repo small; sharper 2× review copies via `--dart-define=GOLDEN_DPR=2 --dart-define=GOLDEN_DIR=review` into git-ignored `test/review/`. Goldens are rendered on macOS; CI must run them on macOS too (or tag them) because font rasterisation differs on Linux.
- **Formatter width pinned to 120** in `analysis_options.yaml` (it had been applied by hand).
- New dependency: none. Gallery now depends on `lucide_icons_flutter` directly for `forceCompileTimeTreeShaking()`.

### Step 6 · l10n and core packages (2026-11-30)
- **`gys_l10n`**: 61 ARB strings (en template with descriptions; or/hi each flagged `TODO(l10n-review): machine draft`). Generated Dart is committed (`cd packages/l10n && flutter gen-l10n`) so apps and CI need no codegen step. `nullable-getter: false` so `context.l10n.x` needs no `!`.
- **Delegates**: our own `GysLocales.delegates` = `AppLocalizations.delegate` + `material_ui`'s `GlobalMaterialLocalizations.delegates`. The generated list points at the pre-split SDK Material delegate, which `material_ui` widgets don't read. Material ships Odia and Hindi, so date pickers and TalkBack hints localise too.
- **Digits stay Latin** in Odia and Hindi: that's what customers type, what shops print, and what the drafts use. Revisit with the native-speaker review.
- **Money**: our own lakh grouping (`₹1,23,456`) instead of `intl`'s `en_IN` NumberFormat: deterministic across locales (`intl` has thin `or` data) and trivially tested. Whole rupees unless there are paise.
- **IST without a timezone package**: India has a single zone and no daylight saving, so IST = UTC + 05:30, applied after `toUtc()`. "Today"/"Tomorrow" compare IST calendar days.
- **Weekday/month names** are our own short tables (en/or/hi), not `intl` date symbols: consistent with the copy drafts and no async symbol loading. Odia/Hindi times say the part of the day first ("ସନ୍ଧ୍ୟା 6:05", "शाम 6:05"), as people say it.
- **Measurements**: stored in mm; shown rounded to tape marks (¼ in, ½ cm). The stored mm changes only when the customer edits, so switching units never drifts. `MeasurementField` stays unit-agnostic; callers use `Measurements`.
- **`gys_core`** dependencies (all checked on pub.dev 2026-11-30): `flutter_riverpod` 3.5.0 (6 Nov 2026, state + DI, brief names Riverpod), `supabase_flutter` 2.18.3 (12 Oct 2026, official client), `connectivity_plus` 7.3.2 (1 Oct 2026, Flutter Favorite). No logging package: `dart:developer` + our redaction is enough.
- **Supabase publishable key**: the SDK deprecated `anonKey` for `publishableKey`; config key is now `SUPABASE_PUBLISHABLE_KEY` (`.env.example` updated). Plain `http` is accepted only for a local dev stack (localhost / 10.0.2.2).
- **Failures** are a sealed `AppFailure` family; repositories return `Result<T>` (`Ok`/`Err`) instead of throwing. Server error text never enters a failure (it can echo user data); Postgres codes map to kinds (42501 → forbidden, 23505 → conflict, PGRST116 → not found…).
- **Logger**: free text scrubbed of emails, phone-like and 6+ digit numbers; structured fields dropped unless allow-listed (ids and technical facts only); exceptions logged by type only; release keeps warn+.
- **Connectivity** is a hint ("has a network"), not proof of internet: request failures (`NetworkFailure`) stay the source of truth.
- Gallery now takes UI strings from ARB and prices/dates from `GysFormat` with a fixed preview "now" (Fri 4 Dec 2026, 10:00 IST); hand-typed weekdays were wrong (12 Dec 2026 is a Saturday).

### Step 7 · app shells, flavors, icons, local Supabase (2026-11-30)
- **`packages/shell` (`gys_shell`)** holds the start-up flow both apps share, so customer and partner differ only in their tabs: splash → (config error | maintenance | force update) → language picker on first launch → home with bottom nav (rail ≥ 600 dp) + offline banner.
- **Start-up rules** (spec §278, edge cases 77, 291): `maintenance_mode` → maintenance; app version < `min_version` → force update; `app_config` fetch fails with `NetworkFailure` → let people in (offline banner); any other failure while online → maintenance with retry (covers a paused free-tier project). Each step is a provider, so tests override them.
- **Splash**: the native splash (flutter_native_splash, ivory + maroon mark, with a dark variant so dark phones don't flash ivory) hands over to `BrandSplash` with the mark at the same 144 dp size and position; then the wordmark and a motif band fade in. Shown at least 900 ms so it reads as a moment, not a flicker.
- **Language picker**: title in all three languages at once (nothing chosen yet); the button and hint switch to the tapped language live. Preselects the device language if we speak it, else English. Choice saved with `shared_preferences` (2.5.6, 5 Oct 2026). Profile tab already lets people change it; the app re-renders without restart.
- **PLACEHOLDER brand mark** (replaced 2026-12-06 by the real logo, see below) until the designer's logo: one stepped ikat lozenge drawn in code (`BrandMark`). Icons and splash PNGs are rendered from it (`packages/design_system/test/tool/brand_assets_test.dart`), then `flutter_launcher_icons` 0.14.4 and `flutter_native_splash` 2.4.8 (dev-only) generate Android resources. Customer icon: maroon on ivory. Partner icon: ivory on maroon, so the two are told apart on a shop owner's phone. Adaptive + monochrome (themed) icons included.
- **Flavors** dev / staging / prod (`applicationIdSuffix` `.dev` / `.staging`, names "GYS Dev", "GYS Staging", "GYS Partner Dev"…) so all three install side by side. Prod names: "GetYourServices" and "GYS Partner" (launcher labels truncate ~12 characters) — to confirm with the user.
- **New deps**: `package_info_plus` 10.2.2 (1 Oct 2026, app version for the min-version check), `url_launcher` 6.3.3 (2 Oct 2026, Play Store link). supabase_flutter stays on stable 2.18.3; v3 is still a dev pre-release (3.0.0-dev.18) with breaking changes — revisit when it's stable.
- **`app_config` migration**: single row (`id = 1` check), `min_version` semver-checked, `maintenance_mode`, `updated_at` via a `security invoker` trigger function with empty `search_path` and execute revoked from API roles. RLS on; one `select` policy `to anon, authenticated`; table grants revoked then `select` granted explicitly, so access doesn't depend on Data API default grants. No write policy: app users can never change it. pgTAP test covers shape, RLS, read for both roles, denied writes, and the semver check.
- **Not done (blocked by disk space, 99% full)**: `supabase start` (OrbStack stopped mid-download), running the pgTAP test, building dev APKs, the on-device cold start. Code and config are in place.

### Supabase cloud instead of a local stack (2026-12-01, user decision)
- **Backend runs on Supabase cloud; no local Docker/OrbStack stack.** The local stack needed several GB of images on a nearly full disk and kept the device run blocked.
- **Projects**: one cloud project now, used by the **dev** flavor. First created as `cthqckzduksnoxidjemg` in Seoul (ap-northeast-2); recreated in **Mumbai (ap-south-1)** as `dkehjmdkydsdjxffzsgs` (user decision 2026-12-01; Seoul project deleted): ~60–100 ms closer to Bhubaneswar per request and data stays in India (DPDP). Staging/prod also go in ap-south-1. Staging and prod projects are created nearer launch (with the Pro upgrade); until then those flavors have no backend.
- **Migrations and tests**: `supabase db push --remote` to the linked dev project (CLI 3.x targets the local stack unless told `--remote`). `supabase test db --remote` still needs Docker for `pg_prove`, so `tool/db_test.sh` sends each test file through `supabase db query --remote` instead and reads pgTAP's own session counters (plan / ran / failed) before the file's `rollback`. It reports a summary per file, not each assertion; checked that a deliberately failing file exits 1 and that nothing (not even the `pgtap` extension) persists. Claude may push and test against dev without asking each time; any staging/prod project needs explicit approval.
- **Trade-offs accepted**: no offline backend; a free project pauses after a week idle (the start-up flow already shows maintenance with retry); tests share the dev database, so they must stay self-contained and roll back.
- `AppConfig` still accepts plain `http` for localhost / `10.0.2.2` (the unit and widget tests use it); every real `.env.*` uses the project's `https` URL.
- **AGP 9 `resValues`**: the flavors' `resValue("string", "app_name", …)` needs `buildFeatures { resValues = true }` now (off by default); added to customer and partner. Found on the first real APK build.
- **Supabase MCP stays `read_only=true`** (`.mcp.json`, committed: holds only the project ref, no secret). Schema changes go through migrations only, so the agent never needs write access through MCP.

### Step 8 · CI, audit, polish, DESIGN.md, perf (2026-12-03)
- **CI = GitHub Actions on ubuntu** (`.github/workflows/ci.yml`, user decision): l10n-generated-code check, `dart format --set-exit-if-changed`, `flutter analyze`, every package's tests, then dev APKs (`--release --split-per-abi`, debug-signed until Play prep) for customer and partner uploaded as a run artifact. Flutter pinned to 3.50.1. Golden failures upload their diff images.
- **Golden tolerance only in CI** (user decision): goldens stay macOS-rendered and exact locally; CI passes `--dart-define=GOLDEN_TOLERANCE=0.5` (≤ 0.5 % differing pixels) for Linux anti-aliasing. Lives in a new dev-only workspace package `packages/test_support` (`TolerantGoldenComparator`, installed by each package's `flutter_test_config.dart`), with its own tests (within / beyond tolerance). If Linux CI exceeds 0.5 % the fix is to tune this number once with evidence, not to skip goldens.
- **CI secrets** `DEV_SUPABASE_URL`, `DEV_SUPABASE_PUBLISHABLE_KEY` (the publishable key is client-side by design, but still kept out of the repo); the APK job fails with a clear message if they're missing.
- **Pre-commit hook** `.githooks/pre-commit` (format check on staged Dart files + `flutter analyze`); enable per clone with `git config core.hooksPath .githooks`. Tests stay in CI (too slow for a hook).
- **Perf run on the user's phone** (OnePlus CPH2649, Android 17, profile mode; user decision) instead of the low-end emulator, which needs ~12 GB of free disk. This phone is mid-range and runs at 90/120 Hz, so its numbers flatter a 2–3 GB RAM phone; the emulator run stays open until there's disk. `integration_test/perf_test.dart` + `flutter drive --profile --no-dds` (DDS blocked the on-device VM-service connection). The test waits fixed real frames instead of `pumpAndSettle` because some gallery pages loop (shimmer, spinners).
- **Impeccable audit fixes** (native audit, Flutter source + device screenshots):
  - `SettingsTile`: title and value were both flex 1, so at 200 % text the title broke mid-word ("Langua/ge") and the value+chevron floated short of the edge. Now the title takes the remaining width, the value keeps its own width up to 45 % and sits flush at the end, and from 1.5× text the value moves under the title. Title column is `MainAxisSize.min`. Tests: `settings_value_flush_end`, `settings_value_stacks_at_large_text` (both fail on the old code).
  - Android Back on a non-first tab now returns to the first tab (`PopScope` in `ShellHome`); Back on the first tab leaves the app. Test: `back_on_other_tab_returns_home`.
  - New token `AppSpacing.contentMaxWidth` (600 dp): the profile list centres on wide windows instead of stretching edge to edge in landscape.
  - Raw durations promoted to tokens: `AppMotion.shimmerPeriod` (1.4 s loop, outside the 300 ms rule because it is a loop, stops with reduced motion) and `AppMotion.splashMinimum` (900 ms). Snackbar dwell times (4 s / 7 s) stay inside `AppToast`: they are reading time, not motion.
- **DESIGN.md** written with `/impeccable document` (scan mode) from the shipped tokens; North Star "The Handloom Boutique", colour names Sambalpuri Maroon / Kansa Gold / Linen Ivory / Lamp-black Ink, components "calm and sure-handed" (user choices). Sidecar `.impeccable/design.json`. Code wins if the two disagree.
- **Skill-vs-brief / platform translations**: `design-taste-frontend` is a marketing-website skill whose scripts and finish gate check HTML in Chrome; none of them can run on a Flutter app. Applied its final checklist by hand, translated: hover → pressed (`PressScale` on every tappable card, chip and button), "one system" (one button family, one card style, one radius scale) → passes, a11y names/headings → covered by the Android guideline tests, contacts → no phone numbers in UI copy, never-violet → passes (theme sets every ColorScheme slot). Its photo/hero/section rules don't apply to an app shell and were skipped.
- **Perf results (profile, OnePlus CPH2649, 2026-12-03)**, 16.7 ms budget: scrolling all gallery pages 9,931 frames, build avg 0.6 / p99 2.2 ms, raster avg 1.9 / p99 4.5 ms, 1 frame over; theme switch p99 build 13.3 ms, 1 over; language switch p99 build 17.2 ms, 5 of 296 over (every string and font re-laid out, first Odia shaping). Scrolling has lots of headroom; theme and language switches are one-off actions but are the first things to watch on a 2–3 GB phone. Raw numbers in `docs/perf/`.

### Step 8 · `/review-animations` (run by the user, 2026-12-03) — findings, all fixed

| Before | After | Why |
| --- | --- | --- |
| `otp_field.dart:98` `AnimatedContainer(duration: m.micro)` on the active OTP box | plain `Container` (snaps) | The highlight moves on every keystroke; keyboard-driven motion never animates |
| `app_metrics.dart:90` `microCurve = Curves.easeOutCubic` | `Cubic(0.23, 1, 0.32, 1)` | Built-in curve too weak for press feedback; strong ease-out from STANDARDS |
| `app_chip.dart:43` chip selection 200 ms `standardCurve` | 120 ms `microCurve` | Filter chips are toggled tens of times a day: reduce |
| `pickers.dart:288` `AnimatedPadding` with a constant padding | `Padding` | Animates nothing; dead motion widget on every row |
| `pickers.dart:302` `AnimatedSwitcher` default (pure fade, linear) | fade + scale 0.9→1, `microCurve` | No pure-fade entrances; strong ease-out |
| `overlays.dart:155` dialog `AnimationStyle` without a curve (Material default) | `curve: AppMotion.standardCurve` | Use our strong curve, not the default |
| `photos.dart:300` drag release: 200 ms tween back, no drag-start handler | `onVerticalDragStart` stops the settle; spring back with `AppMotion.sheetSpring` + release velocity (`AnimationController.unbounded` + `SpringSimulation`) | Gestures must be interruptible and keep velocity; the old tween fought a finger that re-grabbed mid-settle |
| `photos.dart:291` dismiss on release velocity > 700 px/s | dismiss on > 120 px, or average speed > 0.11 px/ms over at least 24 dp (gesture timestamps) | A flick should be enough (STANDARDS momentum rule); 24 dp floor stops jiggles closing the viewer |

Reviewed and kept: bottom sheet 280 ms on `Cubic(0.32, 0.72, 0, 1)` (STANDARDS drawer curve) with exits ×0.8; `PressScale` 0.97 at 120 ms in / 96 ms out (asymmetric); predictive-back page transitions; offline banner `AnimatedSize` (measured height, the documented exception); scroll-linked top-bar collapse; splash fade + slide (rare, first launch); start-up `AnimatedSwitcher`; skeleton pulse (constant loop, stops with reduced motion); tab switches have no animation (frequent).

**Skill-vs-brief conflict (brief wins):** STANDARDS says reduced motion should be "gentler, not zero" (keep opacity). The brief and Android's "Remove animations" setting say instant or opacity-only, and `AppMotion` zeroes every duration. Kept as is.

New tests: `otp_active_box_snaps`, `photo_viewer_flick_dismisses_without_reaching_threshold`, `photo_viewer_catch_mid_spring_follows_finger` (both viewer tests fail on the old code); `photo_viewer_drag_down_dismisses` now uses timed drags and covers the jiggle case.

### CI goldens move to macOS (2026-12-03, user decision)
- First CI run (#47149266443): format, analyze, l10n and every non-golden test passed on Linux; **113 goldens failed at 0.6–6.2 % differing pixels** (median 3.5 %): Linux anti-aliases text differently and every screen is text-heavy. A tolerance that wide (~6.5 %) would hide real regressions (a whole button recolouring is < 1 % of a page), so the Linux-tolerance plan is dropped.
- Correction: macOS runner minutes are only metered on private repos; this repo is public, so they're free. Tests now run on `macos-latest`, exact; format/analyze/l10n and the APK builds stay on `ubuntu-latest`.
- `packages/test_support` stays: if GitHub's macOS version anti-aliases slightly differently from the dev Mac (macOS 26.7), a small, evidence-based tolerance can be set there with `--dart-define=GOLDEN_TOLERANCE`.


## 2026-12-03 · Section 2 decisions (user answers)

| # | Topic | Decision |
|---|---|---|
| 1 | Commission | 8–12 % per partner, default 10 %, set only by the master admin after talking to the shop. Minimum fee and flat monthly plan: not decided yet (user, 2026-12-04); built as admin settings that default to off, so they can be switched on later without a schema change. |
| 2 | Areas | Claude drafts ~40 Bhubaneswar localities in en/or/hi: `docs/seed/areas_draft.md`, user checks before it becomes a seed migration. |
| 3 | OTP email | Supabase's built-in email sender for now. Limits: a few emails an hour, and it only delivers to addresses of the Supabase project's team members, so it works for our own testing only. A real provider (Resend / SES + our domain) is a release-prep task. |
| 4 | Admins | One master admin (`super_admin`) on the web dashboard (`apps/admin`). Granted by a SQL script that reads the email from a local env var, never committed (the repo is public) and never from an app. |
| 5 | Mobile number | Required for customers and partners (owners and staff), verified by **WhatsApp OTP** (user, 2026-12-04): Meta WhatsApp Cloud API authentication template, sent from a Supabase Send SMS Hook Edge Function (no Twilio fee; no DLT needed). ~₹0.115 per delivered code + GST. Dev uses Supabase test phone numbers (nothing sent). Meta business verification at release prep; SMS fallback only if users without WhatsApp show up. Login stays email OTP for now. |
| 6 | Timers | (user, 2026-12-04) Shop must answer a request: 1 hour of shop opening time (pauses while closed). Customer must accept a quote: 24 h. Catalogue: no fixed hold; the customer prebooks the slot they'll come in, and the item is held until that slot ends; a shop may require a non-refundable token (paid to the shop's UPI, v1 holds no money). 15 % over-estimate approval confirmed. All admin-configurable. |
| 7 | Order code | `BBS-YYMM-NNNN`, number restarts each month. |
| 8 | Women tailors | Shop declares it; admin verifies → "Verified" badge (icon + text, never colour only). |
| 9 | Environments | Dev project only for Section 2; staging/prod at release prep. |
| 10 | App names | **Dwaartak** (customer) and **Dwaartak Pro** (partner), user 2026-12-04. Domains dwaartak.com / dwaartak.in were free on 2026-12-04 (registry whois); web + app-store search found no conflicting brand. Formal IP India search (classes 9, 35, 37, 40, 42, 45) still to be done by the user before launch. Code still says GetYourServices; rename (labels, applicationId `in.getyourservices.*`) must happen before the first Play upload because the applicationId can never change afterwards. |

### Roles and permissions (user brief + how similar apps do it)
User brief: one master admin on a website who can edit and remove sellers; a partner admin (owner) who runs their own shop and changes contact details but not commission; employees with IDs who see and do only their job.

What comparable products do and what we take from each:
- **Food-delivery partner apps (Zomato / Swiggy style):** one owner per outlet; owner adds staff by mobile number with preset roles; money and contract screens are owner-only. → preset roles, invite by mobile.
- **Shopify staff accounts / Square Team:** every person has their own login; owner picks a role and can toggle a few extra permissions; every action is attributed to a person; removing someone ends access at once. → own login per employee, a few toggles on top of presets, activity log.
- **Marketplace admin practice (Urban Company, Amazon Seller):** sensitive changes (bank details, shop name/address, ownership) need re-verification; admin edits are audited with a reason; admin uses a second factor; lost-phone recovery goes through support with an ID check, never a self-service bypass. → same rules.

Model:
- **Platform:** `super_admin` (one person now) does everything; `support` exists in the schema for later but grants nothing in v1. Admin login requires MFA (aal2) and RLS checks it. No impersonation: admin gets a read-only "view as partner".
- **Shop:** exactly one `owner` (ownership transfer only through admin). Staff presets `manager`, `staff`, later `runner`, plus three owner toggles: edit prices, send quotes, see customer phone numbers.

| Action | Owner | Manager | Staff | Runner (later) |
|---|---|---|---|---|
| Accept / decline requests | ✓ | ✓ | ✓ | — |
| Send quotes | ✓ | ✓ | toggle | — |
| Update order status, measurements, notes, photos | ✓ | ✓ | ✓ | assigned only |
| Edit prices / catalogue | ✓ | toggle | — | — |
| Hours, holidays, shop open/closed | ✓ | ✓ | — | — |
| Shop profile, photos | ✓ | ✓ (re-review if name/address change) | — | — |
| See customer phone (active orders) | ✓ | toggle | toggle | assigned only |
| Earnings, commission, statements | ✓ (read; rate set by admin) | — | — | — |
| Documents, agreement | ✓ | — | — | — |
| Invite / pause / remove staff, activity log | ✓ | — | — | — |
| Change own mobile / email (OTP on the new one) | ✓ | ✓ | ✓ | ✓ |
| Delete shop | ✓ (blocked while orders active or commission unpaid) | — | — | — |

- **Employee IDs:** not a username/password (shared passwords leak and can't be revoked per person). Each employee signs in with their own verified mobile; the shop gives them an employee ID `EMP-01…` shown in the activity log and order history ("Marked ready · Ravi · EMP-03"). Invites are a one-time code valid 48 h.
- **Enforcement:** permissions live in the database (`partner_members` with role + toggles; helper `has_shop_permission(shop, perm)` used by RLS and by `transition_order`), so a modified app can't bypass them. Every role × table combination gets a pgTAP test.
- **Re-verification:** changing shop name or address on a live shop sends it back to admin review (listing stays up); changing a mobile or email needs an OTP on the new one; a commission increase needs the owner to re-accept the agreement.

### Capacity, ready dates and reply rate (user, 2026-12-04)
- Each service has its own turnaround days and daily capacity. The ready date is computed, not typed: drop-off day + turnaround, then the first open day with free capacity for that service. Customer can only push it later (earlier = express). Partner can override a day's capacity.
- Reply rate (30 days) + typical reply time are shown on every shop card and feed "recommended" sorting, so responsive shops win customers.
- Catalogue token: non-refundable only when the customer doesn't come; refunded whenever the shop cancels or the item is gone, and shown + agreed before paying. This keeps it fair to customers and in line with India's e-commerce consumer rules, which don't allow keeping money when the seller is at fault.
- Hold without payment (user, 2026-12-04): labelled "Holds without payment · subject to demand"; the shopkeeper must confirm each hold (same 1-opening-hour reply timer); customer sees "Waiting for the shop to confirm" until then.

### Section 2 build notes (2026-12-04)
- **Languages scale without migrations** (user): translated names are `jsonb` `{"en": ..., "or": ..., ...}` checked by `private.is_i18n` (English required as last fallback, keys are language codes). App fallback chain: chosen language → state language → English. `languages` table lists what the apps offer; a new language = row + ARB + font + WhatsApp templates.
- **Places:** `states` (default language) > `cities` (order-code prefix, timezone) > `areas`. The state's language is suggested first; the user can pick any.
- **Private helpers:** `private` schema, never exposed, no `usage` for app roles. Helpers that policies call are granted `execute` and use SQL-standard bodies (`begin atomic`) so they bind at creation and need no schema usage at run time (a plain SQL body failed with "permission denied for schema private").
- **Admin = row in `platform_admins` + MFA session (`aal2`).** Granted only by `tool/grant_admin.sh` with the email in an env var (public repo).
- **One permissive policy per table/role/action** (advisor 0006): "own row or admin" in one policy.
- **pgTAP runner:** `supabase db query` returns only the last result set, so the runner rewrites each `select` at column 0 into an insert into a temp `_tap` table and returns every TAP line at the end. Fixture calls return `# ctx:` lines.
- **RPC pattern** (advisor 0029): `public.<rpc>` is a one-line `security invoker` SQL wrapper (what the Data API exposes); the `security definer` implementation with every check lives in `private`. Same behaviour, nothing privileged in the exposed schema.
- **Booleans in checks:** helper predicates always return true/false (`coalesce`). A null from `is_super_admin()` was harmless in policies (null = deny) but `if not null` in plpgsql does not raise; caught by the shops tests.
- **Invites:** 8-character code from an alphabet without look-alikes, stored only as sha256, valid 48 h, single use, and only for the mobile number it was issued to (the invitee must have verified that number), so a forwarded code is useless. Re-joining keeps the old EMP code.
- **Shop secrets split out:** `partner_private` (UPI, GST, Udyam) is owner + admin only, so the public `partners` row can be read by anyone for live shops without column tricks. The UPI id reaches a customer only through the token-payment flow (step 6).
- **Measurement sharing is per family member per shop**, not per measurement set: versions keep flowing to a shop the customer chose, and one switch revokes everything (DPDP consent per shop). Admins and runners cannot read measurements; giving support access is a later explicit decision.
- **Orders are read-only tables for apps.** Every write is an RPC; status moves are checked against `private.order_transitions` (flow, from, to, actor). "internal" moves (quoted, confirmed, received, delivered, token → reserved) can only happen inside their RPC, which enforces the extra rule (quote valid, 15 % approval, payment recorded, token marked).
- **Capacity counts the ready date**, per service: booked = items whose (revised or promised) ready date is that day and whose order is still live. A day with nothing booked accepts any quantity, so a big order is never refused outright; it just takes the whole day. Concurrent requests to one shop are serialised (row lock on the shop) so two customers cannot both take the last slot.
- **Customer name on orders is a snapshot**, so shops never read customer profiles; the phone comes only through `get_customer_phone` (permission + 7-day window).
- **Flow A final amount vs quote** (15 % rule at delivery) is not enforced yet: delivery records what was collected. Revisit in the Flow A section with the delivery screen.
- **Reply rate excludes** requests still waiting for an answer and requests the customer withdrew before any answer, so a shop is never marked down for a request that is not yet due. Typical reply time is the median, not the mean (one slow day does not dominate).
- **On-time % uses the original promised date**, so revising the date never improves the score (spec §11).

### Sign-in (step 10, 2026-12-04)
- **Login is mobile + WhatsApp code** (user choice, replacing email OTP): Supabase's free built-in email sender only sends a magic link (template edits need custom SMTP or a paid plan) and only to project team members. Phone-first login also matches what Indian customers expect and needs one code instead of two. Email becomes optional later (receipts, recovery).
- **Auth config is in `supabase/config.jsonc` and pushed with `supabase config push`** after `supabase config diff`. The stock file would have *weakened* dev (email confirmations off, TOTP MFA off, pooler sizes), so it was first aligned with the live values. Secrets (`SEND_SMS_HOOK_SECRET`, `DEV_TEST_OTP`) live in git-ignored `supabase/.env`; the code-only email templates are kept (commented) for when SMTP exists.
- **Test numbers** `+91 90000 0000{1..9}` sign in on dev with a fixed code from `supabase/.env` (not in the public repo). Supabase requires an SMS provider even for test numbers; the WhatsApp hook is that provider.
- **Edge Function `whatsapp-otp`** verifies the Standard Webhooks signature, validates the number and code, sends Meta's authentication template (body + copy-code button), and logs only the HTTP status on failure (Meta can echo the number). Tested with Deno (`deno test supabase/functions/whatsapp-otp`), deployed with `--no-verify-jwt` (Auth calls it with the hook signature, not a user JWT). Meta Graph API version is an env var (default v23.0): confirm the current version when the Meta account is set up.
- **Data layer:** `AuthRepository` / `AccountRepository` in `gys_core` (Supabase implementations + in-memory fakes in `package:gys_core/testing.dart`), every call returns `Result`. Auth errors map to `ValidationFailure(code)`, `RateLimitedFailure`, or `ServerFailure('auth hook')` so the UI can say exactly what happened.
- **Phone input** accepts what people paste (`+91 98765 43210`, `09876543210`) and keeps 10 digits starting 6-9; the code screen shows only `98xxxxxx10`.
- **Sample data is never a migration**: `supabase/seed/dev_seed.sql` via `tool/seed_dev.sh`, which checks the linked project is dev. Seeded auth users need their token columns as '' (Auth fails with "Database error finding user" on nulls). DB tests share the dev database with this data, so every test scopes reads to its own rows; RLS-limited counts stay global on purpose (they prove a user sees nothing else).
- **Role test accounts (2026-12-05, user request):** the seed gives every role a sign-in-able number: customer ×2, owner ×2 (two shops, to compare isolation), manager, staff, runner, a no-shop joiner with a fixed dev invite code, and a super admin. Plus an admin queue (5 applicant shops from draft to suspended, 5 documents, an unverified women-tailors badge, a pending deletion, audit rows), family members, measurements shared with shop 1 and a full-capacity day. Supabase names the TOTP QR code after the account email, so phone-only accounts cannot enrol an authenticator: the dev admin gets a placeholder `.example` email. The real admin dashboard will sign in by email anyway (section to come). `tool/dev_roles_check.py` checks every role through the live API; its admin-only action is a no-op the status rule refuses, so it changes nothing.

## 2026-12-06 · Brand package (user supplied, docs/brand/)
- **Source:** `docs/brand/dwaartak_brand_guidelines.md` + `dwaartak_design_tokens.json` (v1.0). They win over the Section 1 brief where they differ. All 24 colour tokens and the type families/sizes already matched (Section 1 was built from the same brief); no colour changes.
- **Spelling "Dwaartak"** (user): the guide requires exactly D-w-a-a-r-t-a-k. Launcher names, wordmark, strings and docs changed; package ids (`in.dwaartak.*`) unchanged.
- **Name follows the app language** (user): `l10n.brandName` = Dwaartak / ଦ୍ୱାରତକ / द्वारतक (the guide's lockups); the Latin name is Fraunces, Odia/Hindi use Noto with no tracking. Odia/Hindi strings that mention the brand use the script name. Marked TODO(l10n-review) like every Indic string (the guide also asks for a fluent-speaker check).
- **Tagline** "Craft, Closer to You." on the splash under the wordmark (guide §11: symbol + wordmark + tagline). Odia/Hindi are machine drafts. The splash's motif band was removed: the guide lists the pattern for empty states, packaging and stationery, not the splash.
- **Dwaartak Weave** replaces the ikat motif (gold Bomkai border + maroon lozenges): one stepped diamond with a stepped eye per 160 dp tile plus shared corner diamonds (seamless), two flat colours (`bg` + `primarySoft`), no opacity tricks. Empty states show a 2-tile patch (tile 72 dp).
- **Type:** brand weights are labels 500 / buttons 600 / prices 700, so `label` is now 500 and two styles were added: `button` (600, all button text) and `title` (600, card/list titles and list prices, which were bold labels before). Brand tracking on Latin only: display −0.5, h1 −0.35, h2 −0.2, small +0.1, caption +0.3, uppercase overline +1.0.
- **Icons stay Lucide weight 300:** it draws 1.55 px strokes, weight 400 draws 2 px; the guide's 1.75 px is closer to 300. Outline only, already.
- **Logo (second package, same day):** the user sent `dwaartak_step7_all_application_mockups.zip` (mockups + `app_icon_splash_layers/*.svg`) and three brand boards. The SVG paths (viewBox 200 × 190: outer arch 7, inner arch 5.5, thread 6, gold diamond) are now `BrandMarkPainter`, unchanged, so the mark is code (sharp at any size, themeable). Kept in `docs/brand/logo/`. Light: maroon + gold; dark: rose `#E59AA3` + light gold `#D9B26A` (the package's dark splash). Launcher icons: customer full colour on ivory (adaptive foreground + ivory background layer + monochrome); partner the guide's single-colour "white on maroon" variant. Native splash light/dark regenerated.
- **Logo source caveat:** the guide calls the approved reference image the source of truth and asks that any working SVG be precision-traced against it. The boards (AI-style renders) disagree with each other in detail (gold diamond vs four-point star, thread shape); the guide's text and the package SVG both say diamond, so the SVG wins. When a designer's final vector exists, only the paths in `BrandMarkPainter` change.
- **Splash per the package's splash SVGs / mockup 01:** wordmark maroon on ivory (light ink on dark), tagline as spaced capitals (Latin only: `overline` style; Odia/Hindi plain, never uppercased), short border-colour rule below. No pattern band (guide §11), although one board shows one.
- **Not used in the app (yet):** the boards' bold two-colour ikat pattern is for packaging/social; the app keeps the subtle Weave (guide: 5–12 %). Mockups for the Play Store listing, signage, garment tag, WhatsApp/Instagram, invoice and business card are in `docs/brand/mockups/` for the launch and partner sections. The three board PNGs stay out of the repo (large, and not a source of exact values).

## 2026-12-06 · Google sign-in (customer app)
- **User decisions:** customer app only (shop staff stay mobile-only: invites and employee IDs are tied to the verified number); a Google sign-in confirms a mobile once with a WhatsApp code (keeps "every account has a verified mobile"); if that mobile already has an account, link Google to it.
- **Flow:** native account sheet (`google_sign_in` 7.2.0, the Flutter team's package; latest release 2025-09, stable API) → `signInWithIdToken` → gate shows **Confirm your mobile** while `profiles.phone` is null → `updateUser(phone)` + `verifyOTP(phone_change)` (the Send SMS hook sends it like any code; dev test numbers work). Google name prefills the setup screen (display only, never for decisions).
- **Linking:** `phone_exists` → the new account is empty, so `delete_unverified_account()` removes it (security definer; refuses accounts with a verified mobile or any orders, shop membership, family or consents), the app signs out, sends a sign-in code to the older number, and after the code calls `linkIdentityWithIdToken` with the Google tokens kept in memory only. Google identities can only belong to one user, which is why the empty account goes first. `enable_manual_linking` turned on. Link failure after a successful code leaves the person signed in and says so.
- **Config:** `GOOGLE_WEB_CLIENT_ID` (dart-define, not secret; empty = no button) in `.env.dev`; Supabase provider block in `supabase/config.jsonc` stays `enabled: false` until the Google Cloud clients exist; the web client secret goes in `supabase/.env` as `SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET`.
- **Google "G" colours** are hard-coded in `GoogleLogo`: Google's branding requires the unaltered four-colour mark, the one sanctioned exception to theme tokens. Path data drawn with a small in-house SVG path reader (M/L/H/V/C/S/Z) instead of adding `flutter_svg` for one logo.
- **Blank test numbers** +91 90000 00010–12 (no seed data) to see first-time setup and try linking.
- **Advisor note:** the one remaining advisor warning is "leaked password protection" (an Auth password setting). Dwaartak has no passwords; left as is.

## 2026-12-23 · Which mode the app opens in
- **User rule:** signing in as a shop owner opens the shop side; Profile offers "Switch to customer mode". Implemented for everyone who owns or works at a shop: **every sign-in decides afresh** (shop mode with a shop, customer mode without), ignoring what the previous person on the phone chose. After that, the person's own switch is remembered **for that account** on this device (stored as `account|mode`), so restarting keeps it. While a fresh sign-in is being decided the app stays on the brand splash instead of flashing customer Home.
- **Bug found on the phone and fixed:** the mode check read the session before the Supabase client existed, so the first frame failed (grey screen in release). It now waits for start-up; regression test `before_supabase_starts_the_one_app_never_touches_the_session`.

## 2026-12-23 · ₹99 a month instead of commission
- **User decision (agreed with sales):** shops pay a flat **₹99 a month**, no commission. Starts the **month after the shop first goes live** (go-live month free). The shop pays **Dwaartak by UPI** from Shop → Monthly fee; an **admin marks each month paid** (how: UPI / cash / other, plus a reference as the reason) or **waived**, audited; undo = "Mark due again". **Nothing automatic** when a month is unpaid (admin can still pause a shop by hand). Commission tracking **removed**; the website says the same.
- **Database (`20261223070538_monthly_fee.sql`):** `shop_fees` (row only when paid/waived; no row = due), `my_shop_fees` (owner only, `view_money`), `admin_fees` / `admin_set_fee` (super admin + MFA). Fee and terms version live in two SQL functions (`monthly_fee_paise()` = 9900, `agreement_version()` = `v1-fee99`), so a price change is one migration plus a new agreement version that every owner must accept. Billing months come from `partners.verified_at` (first time live); closed shops stop being listed. Up to 24 months shown to the owner.
- **Commission switched off, history kept:** `commission_rate_on()` returns 0 (new orders freeze 0 %), the completion trigger that wrote `commission_entries` is dropped, and the admin commission functions are gone. The tables stay as history (no data deleted). Older pgTAP assertions about commission now check that none is recorded.
- **Agreement:** versioned by its terms, not by a rate. Point 1 states the fee; point 8 says a fee change needs acceptance again. The database refuses any version but the current one, so an old app can't accept old text. The record stores `fee_paise`; device info says app `dwaartak`.
- **Where shops pay:** `app_config.fee_upi_id` / `fee_payee_name` (a business UPI ID is public, like a shop's). Empty until you give it: the app then hides "Pay by UPI" and says "Dwaartak will tell you how to pay". Each UPI payment's note carries the shop code and month, so the admin can match it.
- **Staff never see the fee** (owner only), same as before with commission.

## 2026-12-21 · One app for customers and shops (docs/sections/SECTION_5_MERGE.md)
- **User decision:** one Play app instead of two, so one closed test (12 testers for 14 days) covers everyone, and shop owners can also book as customers. Shape: one app, switch in Profile (like Airbnb hosting); now, before Section 6; the web merges into one `/app/` too.
- **Kept `in.dwaartak.app`** (and `apps/customer`'s folder name, to avoid churn): `in.dwaartak.pro` was never uploaded to Play, so nothing is lost. The shop screens moved to `packages/shop` (gys_shop), unchanged.
- **Mode = which tabs and gate the shell shows** (`appModeProvider`, stored on the device with shared_preferences like the language). `appRoleProvider` is now overridden with the current mode, so everything that already asked "customer or shop?" (consents source, notifications audience, sign-in options, the shop gate) follows the mode with no other change. The gate is keyed by mode, so switching rebuilds Home from scratch: no state leaks between modes.
- **First launch:** customer mode, except someone who already works at a shop, who starts in shop mode (applied once memberships load; never overrides a stored choice). A web link `?mode=shop|customer` wins on that load.
- **Shared shop phone:** a session from shop code + EMP ID + password (JWT `amr` = password, set by the server) always stays in shop mode and hides "Switch to customer", so a shared counter phone never shows a staff member's own orders or addresses. Read from the token, not stored on the device.
- **"Register your shop"** in customer Profile opens shop mode's existing start page (register, or join with a code); "Back to customer mode" on the start, picker and join pages undoes a mistaken tap.
- **Push:** the one app registers its device once as app `both` (new allowed value) and the queue sends every audience to `both` tokens; old `customer`/`partner` tokens keep working for builds still installed. Pushes already carried `audience`; a tap on a push for the other mode switches mode, then opens it (kept across the Home rebuild). The launch push is handled once per launch, not once per Home. Firebase: one Android app id (the customer one); the shop app's id is no longer read.
- **Unread elsewhere:** the Switch tile shows "N new" for unread notifications in the other mode (text, not a dot).
- **Google sign-in** now shows in the one app (it was customer-only); a Google account still confirms a mobile first, so the staff rule "tied to a verified number" holds.
- **Copy:** invite texts now say "open Dwaartak … Profile → Register your shop → I work at a shop" (en/or/hi; or/hi stay machine drafts).
- **Web:** `/pro/` forwards to `/app/?mode=shop` (a tiny page, since GitHub Pages has no redirects; `_redirects` has a 301 for Cloudflare). Website buttons open `?mode=shop` / `?mode=customer`. Known: reloading a page opened with `?mode=` reapplies it; changing the address bar needs web-only interop, not worth it yet.

## 2026-12-16 · Section 5 step 9 (audit and polish)
- **Impeccable audit (native, Android), Section 5 screens:** booking, order page, What to pay, chat, saved addresses, notifications (customer); requests, counter, hand-over, chats (shop); orders, reports, commission (admin). Evidence: dark mode at 200 % text in English, Odia and Hindi (`tool/audit_shots.sh`), the 200 % no-overflow tests, and the light goldens. Score: accessibility 3, performance 3, theming 4, platform 3, adaptivity 3 = **16/20, Good**.
- **Fixed:**
  - Shop request page: Decline / Accept side by side wrapped "स्वीकार करें" to two lines at 200 % (unequal buttons); the bar now stacks (primary on top) when text is larger than 130 %.
  - "More than 15 % above the estimate" (counter) and "Waiting for the customer to approve" (shop order) used the rose offer banner; a warning now looks like one (`AppOfferBanner(tone: BannerTone.warning)`: warning tint and icon).
  - Notifications: unread was bold text and a maroon icon only; it now also says "New" (icon + word), like the chats list.
  - **Audit tool:** screenshot tests loop over 100 % / 200 % and captured at 100 %, so "200 %" audit shots weren't. `goldenScale` (test support) makes audit mode capture during the 200 % run; normal goldens unchanged.
  - Customer Home / shop-page tests had no booking fake, so their Orders tab showed a load error in audit shots (test only).
- **Known, not fixed (minor):** chat message text can't be selected or copied (long-press opens Report); the shop order history uses a 120 dp time column (fine at 200 % in all three languages); landscape and tablet layouts weren't separately checked (content is width-capped at 600 dp); real-device check of push and photo upload is with the phone check below.

## 2026-12-16 · Section 5 step 8 (admin website: orders)
- **Navigation:** Dashboard, Shops, **Orders**, Customers, Owners & workers, **Reports** (replaces Complaints), **Commission**, GST & documents, Audit log. Nine pages: the side rail scrolls on short windows; narrow windows keep the menu drawer.
- **Dashboard** adds orders today, this month and active (opening Orders), and order problems and reported chats (needs attention, opening the right Reports tab). The "money comes later" note is gone.
- **Orders:** search by order code, shop, customer name or mobile (4+ digits), filter All / Active / Done / Problem (an open report, or on hold after collection), newest first, 300 at most. An order shows status (and "On hold until resolved"), shop and customer, pickup address and notes, the history with who did it (role and EMP ID), items with tags, the bill and what was paid, photos (5-minute private links), and its problem reports.
- **Reports:** three tabs. **Order problems:** "Mark as being looked at" or **Resolve** with an answer the customer reads (required, audited). Resolving a report on an order on hold completes it (disputed → resolved → completed), so its commission is recorded; refunds don't exist (no payments through Dwaartak), so there is no other outcome yet. **Reported chats:** the reported message, who reported it, then "Show the chat" (the whole chat, read-only, the reported message marked); Action taken / Dismiss. This is the only way an admin reads a chat (step 1 rule). **Shop complaints:** the existing list.
- **Discount:** each shop's page shows the app discount and "Change discount" (0–30 %, a reason, audited), next to the commission rate.
- **Commission:** per shop for a month (every live shop, 0 when nothing completed), with a total, month back / forward (not past this month); each shop's page lists commission by month. On completed app orders, on the work after the discount. Statements and invoices are a later section.
- **Database:** migration `admin_orders` (`admin_dashboard` recreated with the new counts, `admin_orders`, `admin_issues`, `admin_update_issue`, `admin_chat_reports`, `admin_resolve_chat_report`, `admin_set_discount`, `admin_commission`, `admin_shop_commission`); super admin with MFA; pgTAP 18.

## 2026-12-16 · Customer APK: release lint off (CI)
- CI's Android lint crashed on `firebase_core`'s sources (NoSuchMethodError in JavaDocParser, a lint bug; local builds don't hit it), failing the customer release APK once Firebase and image_picker came in through the shell. Same setting as the partner app since 2026-12-09: `lint { checkReleaseBuilds = false }`. `flutter analyze`, format and the tests still gate every change.

## 2026-12-12 · Phone review: Home and address location (user)
- **"Your orders" removed from customer Home** (user: too cluttered; the Orders tab is enough). Home is location, search, categories, shops.
- **Exact pickup spot** (user picked "pin from phone, no map" over a Google Maps search + map, a free OpenStreetMap map, or text only): "Use my current location" when saving an address or booking a pickup takes the phone's **precise** position once and keeps it with the address (`customer_addresses.lat/lng`) and on the pickup order (`orders.pickup_lat/lng`). The shop sees "Open in Google Maps" on the request, an external link (`url_launcher`), so spec §5 "no Google Maps in v1" still holds inside the apps: no Maps SDK, no Places API, no billing. The customer still types the flat number and a landmark.
- **Precise location permission** added to the customer app (`ACCESS_FINE_LOCATION`), asked only when the customer taps "Use my current location"; Home still uses approximate location and stores only the area. If only approximate location is allowed, the app says to turn on Precise location (Open settings).
- **Privacy:** the spot is personal data like the address: only the customer and the order's shop see it, never in notifications or logs, cleared with the pickup address 7 days after the order ends (`purge_expired_data`). Migration `pickup_location` (pgTAP 10).

## 2026-12-12 · Section 5 step 7 (collection, "What to pay")
- **One bill for both sides:** the customer's "What to pay" page and the shop's order page show the same `BillSummary` (items − app discount + express + pickup = total), the server's `get_order_bill` gives the total and the shop's UPI ID.
- **Pay the shop by UPI:** a standard NPCI deep link (`upi://pay?pa=<shop UPI ID>&pn=<shop name>&am=<rupees.paise>&cu=INR&tn=Dwaartak <order code>`) opened in the customer's UPI app; the money goes straight to the shop, Dwaartak never touches it. The UPI ID is also shown with a Copy button (no UPI app, or on a computer). The UPI ID shows only once the shop has the items, until the order is completed (step 1 rule); before that the page says the customer pays after the shop confirms the amount. A shop without a UPI ID: "pay in cash at the shop".
- **Hand over (shop):** a ready order's one action. The amount starts as the bill's total (editable, e.g. rounded off), paid by cash / UPI / other (`deliver_order`). The order becomes "Collected"; the amount and how it was paid show on both sides.
- **Customer after collection:** "Did you get everything?" → "Yes, I got everything" completes the order (commission recorded on the work after the discount, step 1), or "Something's wrong" → the problem report (step 6), which now also moves a collected order to **disputed** so it doesn't auto-complete after 72 hours and no commission is recorded until Dwaartak resolves it (step 8). Not confirming: completes by itself after 72 hours (Section 2 timer).
- **Wording:** the bill's footnote already says "pay the shop directly, in cash or by UPI", so the line under it says only that the money goes straight to the shop.

## 2026-12-11 · Section 5 step 6 (customer Orders)
- **Order page:** what and when, then **Progress** (Requested → Accepted → With the shop → In progress → Ready → Collected) with the time of each step from the order's history; the Ready step shows the promised date and, if the shop moved it, "Moved to <date>: <reason>" (warning tone + icon, not colour alone). A request that stopped (declined, cancelled, no reply, not dropped off) shows the steps it reached and how it ended. Items with tags, notes, the shop's **photos** (full screen, pinch to zoom; a line when the shop noted damage on receipt), the estimate / final bill, approve a higher amount, chat, cancel while free, **Get help**.
- **Get help** (my reading of spec §6 "help / disputes", to confirm): a sheet with "Chat with the shop" and "Report a problem to Dwaartak". The report: what went wrong (late, poor work or fit, damaged, charged too much, something missing, shop didn't come or was closed, something else with a note), a note, up to 3 photos; status Sent → Being looked at → Resolved with Dwaartak's answer, shown on the order. **The shop isn't shown the report**; one open report per order; until 30 days after the order ends. Table `order_issues` (customer and admins read; written only by `raise_order_issue`, which checks photos are the customer's own uploads on that order). The admin queue is step 8. Raising a dispute on the order itself after collection stays with step 7.
- **Home:** "Your orders" (up to 3 active, with progress) above the shops; "See all" when there are more.
- **Fixes found on the way:** the bill's amounts weren't aligned to the card's end edge (since step 2); `pg_net` (push, step 3) was installed in the public schema, which the security advisor flags; it now lives in `extensions` (functions stay in `net`, push unchanged; checked on dev). A report photo that can't be decoded shows a placeholder instead of an error.

## 2026-12-11 · Section 5 step 5 (shop counter)
- **Receive line by line** (`receive_items`): actual count or weight, tag number, and a price for items the shop prices on seeing them (quote only, and "from" prices, which are a starting price). Fixed and per-kg prices stay as booked: the counter can't change them. The final amount is worked out on the server from the lines (same rounding as the bill), never typed as a total, so the customer's bill always matches what was weighed and counted.
- **More than 15 % over the estimate** (Section 2 rule, `app_config.over_estimate_pct`): the shop must say why (`orders.final_amount_note`, ≤ 500 characters); the order stays "accepted" and the customer gets "Approve the final amount" with the new total, the estimate and the shop's reason, and can approve (the shop is told) or cancel for free. The comparison is items to items (before discount and pickup); the customer sees totals to pay.
- **Notifications added:** approve_amount (customer), amount_approved (shop), ready_date_revised (customer, with the new date). A customer isn't notified about their own approval.
- **Photos at the counter:** "Photos of the items" and "Photo of damage" (camera), stored in the private `order-media` bucket with their stage; the customer sees them in step 6.
- **Shop order page:** one maroon action following the status (Accept → Receive items → Start work → Mark ready; "received" also offers Mark ready directly, allowed by the transition table). Change ready date (later date + a reason the customer reads; counts against on-time). History with who did what (EMP ID). Owner sees "Undo last change" for a staff status change within 30 minutes (`revert_last_status`, Section 2).
- **Shop Home:** new requests, then Waiting for items, In progress, Ready to collect.
- **CI fix:** the Firebase-variables loop added in step 3 made the CI and website builds fail when no Firebase variables are set (the last `[ -n ] &&` returned false under `bash -e`); now an `if`.

## 2026-12-11 · Section 5 step 4 (chat)
- **Where chat opens:** customer: "Ask the shop" on the shop page (one chat per customer and shop), "Chat with the shop" on every order, a chats button with the unread count on Home. Shop: "Chat with the customer" on each request, a chats button on Home (live shops). A tapped chat notification or push opens the chat.
- **List:** `my_chat_threads(p_partner, p_thread)` (security definer, staff need `respond_requests`) gives the other side's name, what it's about (order code or "Question before booking"), the last message ("You: …", or "Photo"), unread (marked with the word "New" and an icon, never colour alone), who blocked, and whether it's open. Empty chats (opened but never written in) stay out of the list.
- **Chat page:** newest at the bottom; my messages on the end side in soft rose, theirs on the start side; every shop message shows the staff member's EMP ID next to the time (both sides see it, so the shop knows who answered and the customer can name them). Live through Realtime; opening or receiving marks it read and clears that chat's notifications. A line at the top: phone numbers stay hidden. Photos: camera or gallery, resized to 1600 px, uploaded to the private `chat-photos` bucket and shown through 1-hour signed links.
- **Report:** long-press (or the screen-reader action) on the other side's message → reason (rude, spam, unsafe, something else with a note). My own messages can't be reported. Message text is plain `Text`, not selectable, so long-press opens the report menu (found in testing).
- **Block:** the ⋮ menu → confirm → nobody can send until the blocker unblocks; the other side sees "This chat is blocked". Orders are not affected.
- **Closed chats:** order chats close 7 days after the order ends (step 1 rule); the page says so and hides the input.
- **Reply rate counts "Ask the shop":** each customer turn (the first message since the shop last wrote) is a question; answered = a shop message within 24 hours; questions under 24 hours old and unanswered aren't counted yet. Typical reply time includes them. Same 5-item minimum before a rate shows.
- **Shared code:** the chat screens live in the shell package (both apps); `image_picker` added to the shell for chat photos (already used by the shop app; maintained by the Flutter team).

## 2026-12-10 · Section 5 step 3 (shop requests, notifications, push)
- **Who hears what** (`orders_notify` trigger, on every app order): new request → everyone at the shop who answers requests (owner, managers, staff), **urgent** (pushes through quiet hours: the reply clock is running); accepted, declined, expired, cancelled by the shop, items received, ready → the customer; cancelled by the customer, expired (as "missed") → the shop. Params carry the order code and shop name only: never the address, notes, phone or customer chat text.
- **Decline needs a reason** (already a database rule): too busy, we don't do this work, too far for pickup, that time doesn't work, or the shop's own words. Stored as codes like cancel reasons; both apps show them in their own language (`reasonText` in the shell).
- **Push sending:** Edge Function `send-push` (FCM HTTP v1, service account from the `FCM_SERVICE_ACCOUNT` secret, signed in Deno's WebCrypto: no Google library). pg_cron runs `private.kick_push()` every minute; it calls the function through pg_net only when something is due, with a shared secret (`x-push-secret`; function deployed with `--no-verify-jwt`). The function URL and secret live in **Vault** (`send_push_url`, `send_push_secret`), set once per project outside migrations so no secret is in git. `claim_push_batch` / `report_push` are service-role only; claims use `for update skip locked` and are re-claimed after 10 minutes (crashed run). Failures retry after 1 and 5 minutes, then stay `failed`; tokens Firebase calls UNREGISTERED are deleted. Push text is in the person's saved language (en / or / hi) from a small template table in the function (same sentences as the apps' notification list).
- **Device tokens:** `getToken` (FCM registration token). firebase_messaging 17 marks it deprecated in favour of a new Firebase Installation ID "direct send" flow; the HTTP v1 API we send through takes registration tokens, so we stay on the documented path until the new flow is documented server-side. Revisit when upgrading.
- **No google-services Gradle plugin:** Firebase starts from `FirebaseOptions` built from dart-defines (`FIREBASE_*`, public client values in `.env.dev`). The app ids per Android app come from `google-services.json` (`FIREBASE_ANDROID_APP_ID_CUSTOMER` / `_PARTNER`). So staging / prod / CI builds work without a json file; without the values push is simply off. CI and Pages read the values from optional repository variables.
- **Web push:** `firebase-messaging-sw.js` in each web app, registered with a **relative** path and the public config in its URL, so it works under `/app/` and `/pro/` on GitHub Pages (Firebase's default worker path is the site root, which isn't ours there). Firebase JS 13.3.0 compat scripts, the version the Flutter plugin loads.
- **Sign-out forgets the device** (`signOutAndForgetDevice`): the token is unregistered before signing out, so a shared phone never shows the previous person's orders.
- **Scoped role bug caught by a test:** the app role is overridden inside `GysShellApp`'s own provider scope, so providers can't read it; notification and push providers are keyed by audience / role and widgets pass it in. Otherwise the shop app would have listed customer notifications and registered its phone as a customer device.
- **In-app list:** a bell with the unread count on each app's Home (customer: next to the area; shop: next to the shop name), a Notifications page (mark all read), Realtime reloads. Tapping opens the order (customer) or the request (shop); a tapped push does the same.
- **Shop requests:** Home lists open requests, the one closing soonest first, with "Reply within N min" (warning tone under 15 min), reloaded every minute and on Realtime. The request page shows items, customer name, time, pickup address, notes, the estimate; Accept is the one maroon action, Decline opens the reason sheet. If someone else answered first or it expired, the shop is told.
- **Expired / declined → similar shops:** the customer's order page offers "Find another shop", opening the results for the same kind of work.
- **The shared bill and order text** moved from the customer app to the shell package (`orders_ui.dart`) so both apps show the same bill.

## 2026-12-10 · Section 5 step 2 (customer books a quick job)
- **What can be booked:** only quick-job services (`flow_type = 'quick_job'`: alterations, laundry, dry cleaning, shoe care…). `shop_profile()` now returns each service's flow and the shop's `app_discount_pct`. "Book now" shows only when the shop takes requests and has at least one quick job; custom orders (Flow A) and stock (Flow C) come in later sections.
- **One kind per request:** the server already refuses mixing categories ("one request is for one kind of service"), so the form shows kind chips when a shop has more than one, and switching kind clears the picks (with a line saying why).
- **Times:** no slot table. Windows are worked out on the phone from the shop's opening hours: hour-long, starting on the opening minute, a last window of 30–59 minutes kept, leave days skipped, the next 7 open days. The first window starts at least 1 hour from now, because the shop has 1 opening hour to reply. The same windows are used for drop-off and pickup; the server checks the time hasn't passed.
- **Ready date:** asked from the server per item (`earliest_ready_date(service, day the items arrive, qty)`; per-kg counts as 1) and the latest one kept; answers that arrive late are ignored. The customer can pick a later date (up to 60 days), never an earlier one. If they keep the earliest, the request sends no date and the server works it out, so a date that moved in between doesn't block the request.
- **Estimate:** `Bill` in `gys_core` copies `private.bill_of()` exactly (same half-up rounding), so the estimate the customer sees is the bill the shop sees. When an item is priced by the shop on receipt, the total says "Set by the shop" (the server stores no estimate in that case too).
- **Pickup address:** copied onto each order (5–300 characters); saved addresses below. The field says only this shop sees it, for this order (cleared 7 days after the order ends, step 1).
- **Refusals:** the server's fixed English messages for booking are mapped to `BookingRefused` with a reason (shop paused, service gone, ready date moved, time passed, fully booked, no pickup); each has its own message and the form fixes what it can (new date, new times, reloaded shop).
- **After review (user, 2026-12-10):**
  - **Express and pickup cost only when chosen.** Orders freeze `express_pct` (the shop's surcharge, 0 when not express). Bill = items + express − app discount + pickup fee. The discount covers the work (items + express), never the pickup fee; commission is on the work after the discount (total − pickup fee). Express is offered only when the shop has it on, every picked item allows it, and there is a date before the earliest normal one; the customer then picks a date from the day the items arrive (default the next day), and the shop confirms it by accepting.
  - **Cancel with a reason:** free while the order is requested or accepted (the transition table already allowed only these for the customer). Reasons: changed my mind, booked another shop, picked the wrong items, the time doesn't suit, or the customer's own words. Listed reasons are stored as codes (`changed_mind`…) in `status_note` so each app shows them in its own language; free text is shown as typed.
  - **Saved addresses:** `customer_addresses` (kind home / office / other with the customer's own name, address 5–300 characters, up to 10, own rows only: read, add, edit, delete). Text only for now (no map pin). Booking with pickup shows them as chips; a new address can be saved with "Save this address for next time". The order still copies the text, so deleting a saved address never changes a booked order.
  - **App discount in Shop details:** owner only (managers don't see the field); saved with `set_app_discount` after the other details.
- **Left for later steps:** live updates on the order page (it refreshes every 30 s while the shop hasn't answered; push and Realtime come in step 3).
- **Orders tab:** a first version now (active orders with their progress, past orders with the date) so a sent request can be found again; step 6 makes it complete.
- **New icons:** discount (badge-percent), pickup (truck), shop (store), notes, waiting (hourglass), send. **New component:** `AppOfferBanner` (soft rose band) for the shop's offer; the maroon primary action stays the one "Book now" / "Send request" button.
- **Found in testing:** the "check the highlighted parts" message stayed on screen after a successful send and covered the next page; a successful send now clears it.

## 2026-12-09 · Section 5 step 1 (booking, bill, chat and notification data)
- **No notifications table or commission ledger existed** (an earlier note said Section 2 had them; it didn't). Both are new here.
- **Discount on the items only**, never on the pickup fee; rounded to the paisa. Each order freezes the shop's rate and pickup fee when booked, so a later change never alters an open order. The bill uses the final amount once the shop has weighed or counted, else the estimate.
- **Only the owner sets the discount** (`set_app_discount`, the `view_money` permission), not managers: it's a money setting, like commission and payouts.
- **Commission base = items after the discount, without the pickup fee** (Claude's reading of "commission after discount"; the pickup fee pays for the shop's trip). Recorded by a trigger when an app order completes, one row per order, by IST month. Owner and admins can read it; nobody can write it.
- **The customer sees the shop's UPI ID from "received" until delivered** (when the bill becomes real), never before booking.
- **Pickup needs an address and a time.** The address is on the order for the shop's staff and is **cleared 7 days after the order ends**, the same rule as the customer's phone number.
- **Chat:** staff can't open "Ask the shop" with their own shop. A block from either side stops both sides until the blocker lifts it. Only the other side's messages can be reported; a report opens the whole thread to admins. Photos sit in the private `chat-photos` bucket and must be uploaded by the sender before they're sent. Up to 20 messages a minute per person.
- **Chat notifications never carry the message text**, only who wrote and the order code. Several quick messages give one notification per person per 10 minutes. Opening a chat clears its notifications for that person only; other staff still see theirs.
- **Notifications:** one row per person per event; the in-app list and the push queue are the same table. A non-urgent push waits until 08:00 IST during quiet hours (21:00–08:00); an urgent one goes at once. Which events are urgent is decided in step 3.
- **Push tokens:** a token moves to whoever signs in on that device, and each person keeps at most 10 devices per app.
- **Clean-up job (03:00 IST daily):** deletes chat messages older than 1 year and clears old pickup addresses. SQL can't delete Storage files, so photo paths go to `private.storage_deletions`, which the storage clean-up job (paused, on your list) will empty.
- **Realtime** is on for chat threads, messages and notifications, so chats and badges update live (Realtime applies the same RLS).
- **Not yet:** "Ask the shop" counting toward reply rate is step 4, when the nightly metrics job is changed.

## 2026-12-09 · Section 5 direction: booking + chat, no payments through Dwaartak yet (user)
- **No in-app payments for now** (user, 2026-12-09): customers pay the shop directly (cash or UPI). Paying through Dwaartak (gateway, split, cashback points, TCS/TDS) moves to a later stage; the 2026-12-08 decision and the 2026-12-09 fee research stay on file for then.
- **App-booking discount stays:** orders booked through the app get the shop's discount, shown in the app with the full amount including GST and any fees.
- **Bill calculator:** the order has a button that works out what to pay the shop (items, discount, fees, GST, total); the customer pays the shop directly.
- **Chat added** (user): the app is a booking and chatting app. This replaces "in-app chat: out of scope, use WhatsApp deep links" (spec §21). Details in `docs/sections/SECTION_5.md`.
- Cashback points are tied to app payments, so they wait with payments (Claude's reading; to confirm).
- **Answers to the Section 5 questions** (user, 2026-12-09): shop-chosen discount; prices include GST, so the bill shows only the discount and the total; "Pay the shop by UPI" opens the customer's UPI app with the shop's UPI ID (no gateway, no fee); pickup/delivery free or paid as the shop decides, customer picks drop-off or pickup and the time; banner = the discount, or free pickup/delivery when there's no discount; no walk-in orders; push notifications required; commission only recorded per order this section. Full list: `docs/sections/SECTION_5.md`.
- **UPI link caveat:** a `upi://pay` link to a personal UPI ID can be refused or capped by some UPI apps (anti-fraud limits on prefilled payments to non-merchant IDs), and a laptop browser has no UPI app. The bill always shows the shop's UPI ID with Copy (and a QR on wide screens) as the fallback; shops are told a business/merchant UPI ID works best.

## 2026-12-09 · Section 4 step 9 (audit and polish)
- **Audit screenshots instead of a phone.** No phone was connected, so `tool/audit_shots.sh <app>` re-runs an app's golden tests with `--dart-define=AUDIT_SHOTS=<dir>`: `gys_test_support` then sets dark mode + 200 % text and writes every golden as a PNG into `build/audit/<app>/` without comparing or overwriting anything. Tests that set their own text scale reset it, so those screens come out at 100 % dark; their 200 % overflow checks still run in the normal suites. A real phone check stays on the user's list.
- **Back button lines up with the content** (`backAppBar` in gys_shell): the AppBar's leading slot is widened to the page margin (or the centred column's side on wide screens) so the outlined back circle starts on the same edge as the title. Used by `FormPage`, the partner hours error page and the admin shop page.
- **Group headings start on the content edge** (SettingsGroup header lost its 4 dp indent), and **labels above choice chips use ink**, the same as `AppTextField` labels (they were ink2, which read as hint text next to dark field labels).
- **Admin on a narrow window uses a navigation drawer.** Seven pages exceed Material's 3–5 bottom-bar destinations; the bar showed only the selected label and clipped it. Wide windows keep the rail. The menu button uses a Lucide icon (`AppIcons.menu`) like the rest of the app.
- **Admin dashboard tiles fill equal columns** (min 200 dp, up to 5) instead of fixed 250 dp tiles that left a ragged right gap.
- **CI now runs `apps/admin` tests** (they were missing from the loop).
- **Partner release builds skip Android lint** (`lint { checkReleaseBuilds = false }`): lint crashed on image_picker_android's Java sources in CI (NoSuchMethodError in JavaDocParser, a lint bug), failing the APK build. `flutter analyze` and the tests still gate the code; revisit when image_picker or AGP updates.

## 2026-12-09 · Section 4 step 8 (admin website, first version)
- **Same stack:** Flutter web in `apps/admin` reusing the design system, strings and Supabase setup, served at `/admin/` next to the apps (one build, one host). `noindex` on the page; security comes from sign-in + authenticator + database rules, not from a hidden URL.
- **Sign-in:** email + password (accounts made in the Supabase dashboard; `tool/grant_admin.sh` makes one an admin), then TOTP. First sign-in enrols the authenticator (QR drawn with `flutter_svg` 2.5.1, Flutter team, plus the key to type). The database answers admins only in an authenticator-verified (aal2) session.
- **Lists in one call** (`admin_dashboard`, `admin_shops`, `admin_people`, `admin_shop_staff`); everything else is a plain read admins already have through RLS. Search: shop name / code / owner number; people name / number / EMP ID; 300 rows per list for now.
- **Edits through audited functions only:** shop details (name, about, address, landmark, area, phone, languages, serves, taking requests, map spot), GST/Udyam/UPI, a person's name/area/language (not the phone: it's the sign-in), member role/status/switches/name (not the owner: ownership transfer has its own function), complaints. Each needs a reason; before/after/why go to `audit_log`.
- **The database's own refusal text is shown to admins** ("cannot move a shop from draft to live"): it's our text, and admins need the why. Customer and shop apps never show server text.
- **Documents and staff IDs open through 5-minute signed links** in a new tab; nothing is downloaded into the app.
- **Not in this version:** earnings, payments, refunds, commission owed, cashback, payouts (Section 5); support-role admins (only the super admin for now, user decision); app settings (areas, categories, garment list) editing.

## 2026-12-09 · Section 4 step 7 (staff)
- **Shop code:** 6 characters from A–Z and 2–9 without 0/O/1/I/L (easy to read aloud), random, unique, never changes (not in the shop's update grant). 31⁶ ≈ 890 million codes.
- **Password sign-in** (`staff-sign-in` Edge Function, `verify_jwt` off because the caller isn't signed in): shop code + EMP ID → the member's account on the server → Supabase Auth phone + password sign-in → only the session tokens go back, never the user object or phone. Removed/paused members, shops closed, and people without a password all get the same "wrong" answer as a bad password, after a similar delay. Limits: 5 misses per EMP ID in 15 min, 20 per network address in an hour (`private.staff_login_attempts`, trimmed after 7 days by a nightly job). Auth's own rate limit is passed on as "too many tries". EMP IDs are read as typed ("2", "emp02", "EMP-02").
- Known limit: Auth sees every password sign-in coming from the Edge Function's address, so a very busy hour could hit Auth's per-address sign-in limit for everyone; fine at launch scale, revisit with real traffic.
- **Passwords:** at least 8 characters, typed twice; set through Auth (`updateUser`) by the signed-in person; no reauthentication needed on this project (checked live). Forgot password = sign in with the mobile + WhatsApp code and set a new one. Owners can use it too. Leaked-password protection is switched on with step 8.
- **Names:** the owner types the employee's name on the invite; it becomes the member's name when they join (`partner_members.display_name`), editable by the owner. The staff list never shows phone numbers; invites show only the last 4 digits.
- **Invites:** one open invite per number (a new one replaces it); refused if the number already works at the shop; "change prices" only for managers (also enforced in the database). Removed members re-invited keep their old EMP ID (never reused).
- **Masked Aadhaar** (`employee_ids`): file at `partner-docs/<shop>/staff/<member>/<random>`, last 4 digits only, consent required (`save_employee_id` refuses without it), uploaded by the owner or the employee; read by the owner, the employee and admins only (not managers or other staff), checked live. Removing the employee sets `delete_after` = +90 days; bringing them back clears it.
- **90-day deletion** needs the Storage API, so it's an Edge Function (`purge-staff-ids`: list due → delete file → delete record; a failed file keeps its record for the next run). Built and tested, **not deployed or scheduled** yet: it goes with the storage clean-up item you paused, and must run before launch.
- **Roles offered when adding:** Manager and Staff. Runner stays in the database for later (no screens yet).
- **Sharing the code:** "Send on WhatsApp" opens WhatsApp to the employee's number with the message filled in (wa.me link, no WhatsApp API); copy also works.

## 2026-12-09 · Section 4 step 6 (photos, documents, agreement, submit)
- **Packages:** `image_picker` 1.2.4 (Flutter team; camera + gallery, and it resizes on Android, iOS and in the browser, so no separate compression package) and `file_picker` 13.6.0 (photo or PDF documents; works on the web). Both maintained (published 2026-10 / 2026-12).
- **Photos are resized to at most 1600 px, quality 82** (a phone photo becomes a few hundred KB; bucket limit 5 MB). Document camera photos keep 2400 px, quality 85, so text stays readable; picked document files are refused over 10 MB before reading.
- **File type comes from the first bytes** (JPEG, PNG, WebP, PDF), not the file name; names are random hex (the public bucket's paths are what hides a draft shop's files).
- **Order of writes:** upload the file, then the row; if the row fails, the file is deleted. Replacing a front/inside photo deletes the old row, inserts the new one, then deletes the old file. A pending document of the same kind is replaced; approved and rejected ones stay as history.
- **Bug found by the live check:** Storage won't delete an object the caller can't SELECT. work-photos had no select policy (the public reads through public URLs), so deletes failed silently and old files stayed. Fixed with a select policy for shop editors (migration `work_photos_select`) plus tests.
- **Agreement record:** the app sends platform, app, app version and language; the database adds the caller's IP from the request (SPEC §7 "IP/device stored") and drops any other key. The agreement text is 8 plain-language points drafted from the spec (commission after discount, walk-ins free, prices honoured, reply time, customer data only for the order, own photos, pauses after complaints with a reason, leaving, re-accept on a rate rise), version `v0-draft`, marked for a lawyer's review before launch. It promises no review turnaround and no WhatsApp message (neither exists yet).
- **Who does what:** photos = owner and managers; documents, agreement and sending for approval = owner (database: `manage_documents`, `view_money`). Managers see "Only the owner can…".
- **Shop location later:** the checklist's "Shop location" opens the same "I'm at the shop" precise-location step as registration (decided 2026-12-08).
- **Web:** the same screens run in the browser; camera there opens the device camera where the browser supports it, else a file chooser.

## 2026-12-09 · Section 4 step 5 (price list)
- **No new tables:** services, garment types, capacity overrides and stock items (Section 2) already carry the rules (category must be the shop's, quote-only = no price, price change = new version, never deleted, writes need the price permission). The app writes them directly under RLS and treats "no row changed" as not allowed.
- **`my_shops()` returns the owner's per-person switches** (edit prices, send quotes, see customer phone) so the app can hide what a manager can't do; the database still checks every write.
- **Which flow a new service uses** comes from its category: the first non-stock flow (tailoring, embroidery → custom order; laundry, dry cleaning, shoe care → quick job; alterations → quick job, drop off and collect). Not shown to the owner; changeable later if alterations need quotes.
- **Category can't change after a service is created** (orders point at it); hide it and add a new one instead.
- **Prices in whole rupees** in the form (stored in paise); up to ₹9,99,999.
- **Form defaults** (not rules): 3 days to finish, 5 a day, fixed price.
- **One-day capacity** uses the hours permission (owner, any manager), like the database; stock items get photos in step 6.
- Price labels use the same wording as the customer's shop page (`from ₹450`, `₹60/kg`, `On quote`).
- **Web check per step** (user, 2026-12-09): the partner app is built for the web each step (step 5: builds). Running the widget tests inside Chrome (`flutter test --platform chrome`) needs the golden config set aside (it uses desktop file APIs); the first attempt ran 15+ minutes without finishing and was stopped. A faster browser check comes with step 6.

## 2026-12-09 · Admin website scope, web parity, website feedback (user)
- **Admin:** one admin website (no admin app). Step 8 is its first version: dashboard, shops, owners and workers, customers, complaints, GST/Udyam and documents, audit log. Only the user (super admin) for now; admins may edit everything, each edit with a reason, audited. Earnings, refunds, commission owed, cashback and payouts arrive with Section 5.
- **Web and app:** every step works in both; each step's report says how it was checked on the web.
- **Website:** the drawn measurement card no longer shows bust or waist (could read as intrusive at first glance): Shoulder, Sleeve length, Blouse length, Armhole. New section "Made to your measurements" with four licensed stand-in photographs (measuring for a suit, cutting along chalk lines, chikan embroidery, a finished suit lapel), credited on /credits.html; real Bhubaneswar shop photos replace them later.

## 2026-12-09 · Section 4 step 4 (shop details, hours, leave)
- **Details are a plain table update** (existing RLS + column grants: owner/manager only; status and metrics columns stay out of reach). The app checks that a row was actually updated, since RLS skips rows silently.
- **Hours save as a whole week in one call** (`set_shop_hours`), so a dropped connection can't leave a half-deleted week. At most 3 stretches a day (morning, after lunch, evening). Overlaps and closing-before-opening are refused by the existing constraints and reported in plain words.
- **"Add a break"** splits the last stretch around its middle with an hour off (10:00–20:00 → 10:00–14:30, 15:30–20:00), else adds a 3-hour evening stretch; the owner then adjusts the times. A newly opened day starts at 10 AM–8 PM (a starting point, not a rule).
- **Leave rules** (`add_shop_holiday`): from today (IST), at most 90 days per entry, no overlap with other leave. These are app limits, not your business rules: 90 days keeps a typo (a year instead of a week) from closing a shop silently; longer breaks can be added as two entries or by pausing the shop. Removing leave is a plain delete. The Shop tab shows only leave that hasn't ended.
- **Notifying customers with active orders about new leave** (spec §7) waits for orders (Section 5).
- **No fee cap** for visits beyond 5 digits of rupees in the form; radius 1–50 km and express 0–200 % come from the existing schema.
- Languages offered as chips: Odia, Hindi, English, Bengali, Telugu, Urdu (plus any already saved). Endonym list moved to `gys_l10n` (`languageEndonyms`) so both apps share it. In widget goldens the Bengali/Telugu/Urdu chips show boxes because the test fonts don't include those scripts; phones and browsers draw them with system fonts.
- Bottom sheets with form content wrap their body in a scroll view: at 200 % text in Odia the day sheet was taller than the screen (caught by the 200 % test).

## 2026-12-08 · Website and the apps on the web (user request)
- **Front page + the same apps in the browser** (user): a static front page in `apps/website` (English, Odia, Hindi), and the customer and shop apps built with Flutter web at `/app/` and `/pro/`, so shops and customers can use a laptop. One codebase for phone and laptop; the front page stays plain HTML so it loads in about 0.1 s while the app download happens only after "Sign in". Plan and checks: `docs/WEBSITE.md`.
- **Design by the `design-taste-frontend` skill, brand wins** on logo, colours and fonts (its font list bans Plus Jakarta Sans and does not deal Fraunces to software; both forced, recorded here). Kind software, no shader effects (house rule 8: the trade is not technical). Fonts self-hosted and subset to woff2 (17 to 78 KB each) instead of Google Fonts: fewer connections, no third-party request on the front page.
- **Dependencies:** `geolocator_web` (Baseflow, the federated web part of the geolocator family we already use for Android) so "use my location" works in a browser; `http` made a direct dependency of core only to map the browser's `ClientException` to a network failure. Both maintained by the same publishers as packages already in use.
- **Wide screens:** the language picker and every sign-in/setup page keep a centred 600 dp column with their bottom button on it (was full width on a laptop).
- **Stand-ins:** 4 Wikimedia Commons photographs (credited), example shop names and prices inside the drawn app screens; listed in `docs/WEBSITE.md` to replace.

## 2026-12-08 · Pay in the app, discount and cashback (user; changes spec §11 and §21)
- **Pay after the work is done, at the shop, through the app** (user, corrected 2026-12-08): nothing is paid in advance. When the customer collects (the shop has set the final amount), they choose: pay through the app right there (with the offer) or pay the shop directly in cash/UPI (no offer). The shop sees the app payment arrive before handing over.
- **Offer, split with the shop:** the shop gives a discount (example 10 %) on orders paid in the app, as an opt-in shown as "Pay in app, save 10 %"; Dwaartak gives cashback (example 10 %) out of its commission. Exact percentages are admin settings.
- **Cashback = reward points, not money:** credited when the order completes (cancelling can't keep it); usable on any later app booking, up to the full amount; never withdrawable or transferable; expires after 12 months. Kept this way so it stays a loyalty programme, not an RBI-regulated prepaid wallet.
- **Money flows through Dwaartak for app payments** (was: v1 holds no money). Needs a payment gateway that splits each payment between Dwaartak and the shop (e.g. Razorpay Route) and the business KYC from the user. Pay-at-shop orders keep the monthly commission statement.
- **When:** built with booking in Section 5, after shop onboarding. Paying only at collection means no refunds for cancellations (nothing was paid); refunds only through disputes. **Commission is taken on the amount after the shop's discount** (user, 2026-12-08).
- **Proposed by Claude, to confirm in the Section 5 plan:**
  - Cashback 5 % of the amount paid, capped at ₹100 per order. At 10 % Dwaartak keeps ₹0 (₹1,000 order, 10 % off → ₹900; commission ₹90 = cashback ₹90) and loses the gateway fee. 10 % can run as a time-boxed launch offer (admin setting).
  - Dwaartak absorbs the gateway fee from its commission; UPI is the default method in the app.
  - Points used on an order are funded by Dwaartak (the shop gets its full share); new cashback accrues only on the part paid with money.
  - The shop's share is transferred automatically when paid, settled on the gateway's normal cycle (~T+2); no hold.
  - Failed payment at the counter: retry, or pay the shop in cash/UPI without the offer. The shop hands over only on a server-confirmed (webhook) payment, never a screenshot.
  - Dispute refund for a shop-caused problem: taken from the shop's share, Dwaartak returns its commission on that amount, the order's cashback is reversed.
  - Tax: collecting payments makes Dwaartak an e-commerce operator (GST on commission, GST TCS, income-tax TDS under 194-O). Rates and registration to be confirmed with a CA before launch.
- Still open: the numbers (discount, cashback rate and cap, launch offer, fee handling) are set from research at the start of Section 5 (user, 2026-12-08): gateway pricing (Razorpay Route and alternatives), cashback norms on Indian local-services apps, unit economics per order, GST/TCS/194-O rules; then confirmed by the user and a CA.

## 2026-12-08 · Section 4 steps 1-2 (onboarding data, partner app frame)
- **Scope (user):** shop onboarding before quick jobs; small admin web queue; Simple mode later; 5 work photos + front + inside to go live; "I'm at the shop" GPS for the location; admin signs in with email + password + authenticator; Claude drafts the agreement (`v0-draft`, legal review before launch). Staff management added (user): EMP IDs, optional password after a first WhatsApp sign-in (shop code + EMP ID + password), masked Aadhaar + last 4 digits only (Aadhaar Act: no full number stored), remove keeps history.
- **Photos in a table, files in the public bucket.** `partner_photos` rows are public only once the shop is live; the files themselves sit in the public `work-photos` bucket at unguessable paths, as Section 2 set up. One front + one inside (replace = delete then add), 40 work photos max (shop row locked while counting so two uploads can't both pass).
- **Checklist in the database.** `onboarding_checklist()` is the single source for both the app's list and `submit_shop`'s refusal, so they can't disagree. A price list means one active service (quote-only counts) or one stock item (fabric shops). Rejected documents don't count. Location is listed but optional (distances fall back to the area centre).
- **`my_shops()` instead of reading `partner_members`:** one call with the shop status and admin reason, closed shops and paused people left out.
- **Partner tabs Home · Shop · Profile.** Orders returns with quick jobs rather than sitting as an empty tab.
- **Shop choice lives in memory**: several shops → picker after each cold start (spec: "picks the shop after login"); Profile → Switch shop.
- **The sign-in gate keeps the current page while the shop list reloads** (uses the previous value), so pull to refresh on Home doesn't flash the splash.
- **Staff see a note, not the checklist,** while the shop is being set up: only owner and manager can act on it.
- **Step 3:** registration is one form, not a multi-page wizard: six short fields read top to bottom, and a one-page form is easier to fix after an error. `create_shop` takes landmark, spot and phone in the same call (a half-made shop can't happen) and is retry-safe (same owner + name + area within 10 min). Precise location (`ACCESS_FINE_LOCATION`) is asked for in the partner app only, only on "I'm at the shop", and only fixes within 100 m are accepted; the customer app stays approximate. A spot over 5 km from the chosen area's centre gets a warning, not a block (area centres are approximate). `FormPage` (sign-in layout) is now public so the partner app's forms match.

## 2026-12-08 · Section 3 audit (Impeccable, on a phone at 200 % text, dark)
- **Bug found on the device:** postgrest-dart's `.order(column)` sorts *descending* by default, so the home shortcuts showed the last three categories (Fabric, Embroidery, Dry cleaning) and the area list was reversed. Fakes in tests hid it. Fixed (`ascending: true`), and a core test now fails on any `.order()` that does not say which way.
- **Large text (≥ 150 %) stacks instead of squeezing** (`isLargeText`): shop cards put the photo above the details; price rows put the price under the name; home shortcuts go 2 × 2; the status pill wraps (up to 3 lines, rounded rectangle instead of a capsule). At 200 % the side-by-side versions broke words mid-word and cut off "Closed · opens …". The 200 % goldens only caught overflow, not ellipsis; `large_text_test.dart` pins the stacked layouts.
- Opening hours show one time range per line; price-list category headings are a step below the section heading; reviews list is lazy; results screen gained pull-to-refresh; Saved shops uses the centred column on wide screens; status says "opens at 10:00 AM" / "opens tomorrow, …" instead of "opens Today, …".
- Report: `.impeccable/audit/2026-12-07T20-29-54Z__apps-customer.md` (15/20 before fixes).

## 2026-12-08 · Section 3 step 5 (saved shops)
- **User answers:** heart on the shop page and on every shop card; shops now, work photos later (with the photo gallery); private — no counts or names to shops, the public or admins; a shop that stops being live drops out of the list but the save is kept.
- **`favourite_shops`** (customer, shop, saved at; primary key on the pair). RLS: a customer reads, adds (live shops only) and removes their own rows; no update, no admin policy, nothing for anon. Rows go when the account or the shop is deleted.
- **`saved_shops(area)`** returns the same columns as `discover_shops` (+ `saved_at`), newest save first, live only, capped at 200, so the list reuses the shop card. The open-now expression is repeated rather than refactoring `discover_shops` mid-section; if it changes, change both (both are tested).
- **Optimistic hearts** (SPEC §5): one in-memory set of saved ids per signed-in user; the heart flips at once and flips back with a toast if the server refuses. Saving a shop that is already saved counts as done (23505 → ok).
- **Removing in Saved shops** hides the card at once with "Removed from saved shops · Undo"; Undo saves it again and it returns in its place.
- **`SaveToggle`** (design system): Lucide heart outline; when saved, maroon fill painted under the outline so the line weight matches the icon set. Saving settles in from 0.8 to 1 (200 ms, strong ease-out, none with animations off); un-saving snaps. 48 dp, announced as a toggle ("Save shop" / "Saved"). `PartnerCard` gained an `action` slot (row layout); its rating and on-time texts now wrap, which the narrower details column needed at 200 % in Odia.
- **Profile** gets a "Saved shops" group above the settings (shell `ProfilePlaceholder(top: …)`), so the partner app's Profile is unchanged.

## 2026-12-07 · Section 3 step 4 (shop page)
- **User answers:** no booking button until booking exists; report reasons = closed or wrong address · wrong prices or details · rude or unsafe · fake shop or stolen photos · other (note required), admin queue only, one open report per customer per shop; reviews = summary + newest 3 + "See all".
- **One RPC for the page** (`shop_profile`, security invoker, live shops only) instead of six table reads: one round trip on slow networks, and the earliest ready date per service is computed server-side with the capacity rule (`earliest_ready_date`).
- **Work gallery deferred**: there is no work-photo upload yet (partner app), so the page shows the quiet photo placeholder. Comes with the partner profile editor.
- **Call / WhatsApp / Maps** open other apps through `url_launcher` (already a dependency of the shell): `tel:` opens the dialer (never auto-calls), `wa.me/<number>`, Google Maps search URL (no Maps SDK, per SPEC). Only the shop's own public number is used (SPEC §11).
- **Language names** on the page are endonyms (ଓଡ଼ିଆ, हिन्दी, English…), the same in every app language, like the language switcher.
- **Status line** order: paused → on leave → open (closes at) → next opening (skipping closed days and leave) → closed.
- **Dev seed numbers** use +91 1xxxx (not an Indian mobile series) so testers never ring a real person.

## 2026-12-07 · Section 3 step 3 (filters and sorts)
- **No price on shop cards** (user: "remove from 10 rupees part"). `discover_shops` no longer returns a from-price; prices belong on the shop page price list (step 4). With no price on the card, the SPEC's "price low→high" sort and "price range" filter are dropped from the results screen for now; they can return with the shop page if wanted.
- **"Languages spoken" filter deferred**: every sample shop speaks Odia; it adds a row without narrowing anything yet.
- Sort is a chip that opens a single-choice sheet; filters are one sheet applied with "Show shops" (closing the sheet changes nothing), so the list does not reload on every toggle. Filters combine with AND. "Open now" also excludes paused shops.
- An explicit sort leads and "recommended" breaks ties; unknown sort values fall back to recommended (server side, tested).

## 2026-12-06 · Section 3 steps 1-2 (discovery data, customer home)
- **One read for lists:** `public.discover_shops(area, category, query, limit)`, security invoker (RLS still applies) plus an explicit `status = 'live'` so shop members never see their unpublished shop in customer lists. Distance is measured from the customer's *area centre* (not their GPS), so no coordinates ever leave the phone. "Recommended" order: open and accepting first, then distance band (≤ 2 km, ≤ 5 km, further), reply rate, rating, distance. Search matches shop name, area, service, garment, category and stock names in every language; `%`/`_` are escaped. Limit capped at 100.
- **Area centres** (`areas.lat/lng`) are approximate drafts (TODO: check on a map); they only drive nearest-area detection and distances. Nearest area must be within 8 km (Cuttack is ~12 km from Patia, so it is "outside the city").
- **Location:** coarse permission only (`ACCESS_COARSE_LOCATION`), low accuracy, a recent cached fix is reused. First launch asks once (remembered on the device); later launches re-detect quietly only if permission is already granted (like Luzo), never re-prompt. Problems show an inline note with the one useful action (Open settings / Choose area). Only the area is saved (profile).
- **`geolocator_android` + platform interface instead of `geolocator`:** the umbrella package pulls `geolocator_linux` → `dbus ^0.7`, which conflicts with `connectivity_plus` → `nm` → `dbus ^0.8`. Android-first, so the Android implementation is used directly; add `geolocator_apple` for iOS later. Both published 2026-10-19 by Baseflow.
- **Search tab removed** (user): Home · Orders · Profile. The home search bar opens the results screen (search field + category chips); category shortcuts open it pre-filtered.
- **Shoe laundry** category (`shoe_care`, quick job) with 4 services (sneakers, leather clean & polish, sandals, sole whitening); Odia/Hindi names are machine drafts in the database. Categories re-sorted so the home's first three tiles are Tailoring, Laundry, Shoe laundry.
- **Shop card** gained a reply line ("Replies to 92% · usually within 20 min", spec §6) and an availability line ("Closed now" / "Not taking requests"); shops without history say "New on Dwaartak".
- **ARB placeholders with 2+ values must be declared** (typed, in order): untyped placeholders are ordered alphabetically by gen-l10n, which swapped reply % and minutes. Caught by a widget test; all new multi-value strings now declare `placeholders`.
- **Dev sample data:** 44 live shops (10 original + 34) over 23 areas, every category incl. 4 shoe laundries, map positions, Sunday hours for a third, pickup/home measurement/express variety, one paused shop, fabric stock. Metrics are not typed in (the nightly job would wipe them): each shop gets a short order history (requested → accepted → completed, varied reply times, some unanswered requests, some late deliveries, reviews), so the real job computes them.

## Salons and beauty parlours first; tailoring hidden (2026-12-24)
- **Decision (user):** Dwaartak now focuses on hair salons and beauty parlours, booked by time slot at the salon.
  - The flow is like Luzo: services (with description, price and duration) → timings → offers + final bill → Book.
  - Tailoring and laundry code stays in the repo for later use, but is hidden in the app.
  - Plan: `docs/sections/SECTION_6.md`. Custom tailoring orders (the old Section 6) move later.
- **Luzo is a reference for the flow and structure only.** The look, copy and components stay Dwaartak's own (A · Maroon-forward, design tokens).
- **Tagline:** "Craft, Closer to You." becomes "Making life easier." (user's choice, 2026-12-24).
  - The Odia and Hindi drafts are marked for review.
  - The brand guide and the mockups in `docs/brand/` still show the old tagline as history; they are not used by the app.

## Salon bookings: data rules (Section 6 step 1, 2026-12-24)

These follow the user's answers. Where they needed a detail filled in, it was filled the cautious way, as below.

- **Appointments are orders with `flow_type = 'appointment'`,** so chat, notifications, "What to pay", issues and admin orders work as they are.
  - Status path: confirmed → in_progress (arrived) → completed.
  - Side exits: cancelled_by_customer, cancelled_by_partner, no_show.
- **Instant booking.** The salon's row is locked (`select … for update`) while the slot is checked again inside `book_appointment`. Bookings at one salon go one at a time, so the last seat can't be sold twice. Reschedules take the same lock.
- **Seats:** a slot is free while, at every moment of the visit, fewer than `seats` bookings and blocks overlap.
  - Blocked time with no seat count takes the whole salon.
  - Peak occupancy is counted at the visit's start and at every booking start inside it. Overlap counts would over-count.
- **Slot interval:** start times run every `slot_step_min` minutes from each opening time. The services must end by closing. The salon sets the interval (5–240 min, steps of 5).
- **Booking window:** 14 days ahead (`app_config.booking_days_ahead`).
- **Limits per customer:** at most 5 upcoming appointments, and none that overlap (any salon).
- **Cancel:** free until 2 h before (`free_cancel_minutes`). A later cancel is still allowed so the seat is freed, but it is flagged `late_cancel`; there is no penalty in v1. Cancelling after the start is refused.
- **Reschedule:** the customer can move a booking until 2 h before; the salon can move it any time, and the customer is told. An off-peak offer that no longer fits the new time is dropped. A coupon stays, because it counts as used.
- **No-show:**
  - The salon can mark it from 15 min after the start (`no_show_after_minutes`).
  - If nobody marks the visit, the system marks it 1 h after the slot ends.
  - A no-show marked by mistake can be closed as done within a day.
- **Auto-complete:** a visit marked "arrived" but never closed completes 6 h after the slot.
- **Reminder:** one push 2 h before, skipped if the booking was made in the last 15 minutes.
- **Offers:**
  - The salon's own offers: percent or flat, minimum bill, cap, weekdays, off-peak hours, dates, first visit only.
  - Dwaartak coupons: admin-made, with a code, dates, first booking on Dwaartak, a per-customer and a total limit. They apply only at salons that accepted them, and the salon carries the discount.
  - One per booking; the offers page pre-selects the best.
  - The terms are frozen on the order (`orders.offer`). The bill works the offer out on the final amount, so a "from" price that ends higher still gets the right discount, and a bill under the offer's minimum gets none.
- **The shop app-booking discount (0–30 %) isn't used for appointments.** Salons use offers instead, so there is one offer system and the "one offer" rule holds.
- **Who does what:**
  - Seats and interval: the owner or a manager (edit_hours).
  - Offers: price editors.
  - Accepting coupons: the owner only (money).
  - Blocking time, arrived, done, no-show: owner, manager and staff.
- **Hidden tailoring:** `app_config.visible_verticals = {beauty}`. The tailoring categories, flows and data stay in the database for later.

## Salon setup in shop mode (Section 6 step 2, 2026-12-24)
- **Vertical and kind on the shop.** `partners.vertical` (clothing / beauty) is set at registration and never changed by the shop; `partners.shop_kind` (hair_salon / beauty_parlour) is required for beauty shops and the owner or a manager can switch between the two. A check ties them together, so a tailor can't turn into a salon. The plan said `partners.vertical` already existed; only `service_categories` had one, so step 2 added it (existing shops are clothing).
- **Categories must fit the shop.** `create_shop` and a trigger on `partner_categories` refuse a category of the other vertical (a salon can't add Tailoring later).
- **Who a salon serves reuses `partners.serves`.** Women → `{women}`, Men → `{men}`, Unisex → `{men, women}`. No new column; the customer filter in step 3 reads the same field. A salon must choose one at registration.
- **What the app shows comes from `app_config.visible_verticals`** (read at start-up, salons only until the server answers). Registration offers "Tailor or laundry" only when clothing is visible, so the tailoring code keeps working when it's switched back on.
- **Salon menu templates are rows in `garment_types`** with a suggested length and audience (26, written by me as a starting set; Odia/Hindi names are machine drafts). Tapping one fills the name, length and audience; the salon can change all of it. The service keeps the template link (useful for search in step 3) and always stores its own name, so customers see exactly what the salon wrote.
- **Lengths in the form go in 15-minute steps** (the brief); the database accepts any 5-minute step. The start-time gap offers 15 / 30 / 60 min, or "Other" in 5-minute steps (5–240).
- **Shop details for salons** leave out home measurement, pickup, express and the app discount (salons use offers; nothing about them is deleted).
- **Booking settings** save seats and the gap through `set_booking_settings` (edit_hours), then the kind with a direct update (edit_profile column grant).

