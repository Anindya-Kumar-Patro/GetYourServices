# SECTION 1 of 7 — Foundation & Premium Design System

Paste this into Claude Code AFTER you have pasted the master spec (claude-code-build-prompt.md) and told it: "Save this as docs/SPEC.md. Do not build yet." Replace [APP NAME] before pasting.

You are building GetYourServices, a premium Android-first Flutter marketplace for tailors, alterations, laundry, embroidery and fabric/handloom shops in Bhubaneswar, Odisha. The full product spec is in docs/SPEC.md — read it first. This session covers ONLY Section 1: the project foundation and the design system. No business screens, no backend tables except what's listed here.

## 1.0 Skills you must use in this section (installed in this project)

- impeccable → run /impeccable teach (or /impeccable init on newer versions) FIRST to write PRODUCT.md and DESIGN.md using the brief in 1.2–1.6 below. Then use /impeccable shape before each component group, and /impeccable audit + /impeccable polish at the end of the section.
- design-taste-frontend (taste-skill) → use its anti-generic rules and its final checklist on every component and on the gallery screen.
- Emil Kowalski skills (emil-design-eng, animate, review-animations) → use for every motion decision; run review-animations on all motion code before finishing.
- Official Flutter & Dart skills → all Flutter code, theming, routing, l10n, testing.
- Supabase agent skills → only for the local Supabase setup in 1.9.

These design skills are written mostly for web (CSS). Translate their rules into Flutter: CSS cubic-bezier → Cubic(...), CSS variables → ThemeExtension tokens, hover rules → pressed/focused states (mobile has no hover), prefers-reduced-motion → MediaQuery.disableAnimationsOf(context). Record every translation in docs/DECISIONS.md.

If any skill's advice conflicts with this brief, this brief wins for colours, fonts and brand; the skills win on craft details (spacing rhythm, motion curves, hierarchy, copy). Note each conflict in DECISIONS.md.

## 1.1 Brand idea (give this to impeccable as the product context)

- Product: Book trusted local tailors, alteration, laundry and fabric shops. Know the price first, know the ready date, never re-explain your measurements.
- Audience: Women 22–50 in Bhubaneswar (primary), families, working professionals; partner side = shop owners, many not tech-savvy, Odia-first.
- Feeling: A handloom boutique that happens to be an app. Calm, warm, trustworthy, quietly premium. Not a discount app, not a flashy fintech, not a generic SaaS template.
- Anti-references (do NOT look like): purple-gradient AI apps, Urban Company clones, neon delivery apps, glassmorphism, emoji-heavy UIs, stock-photo heroes.
- Inspiration (feel, not copy): Indian handloom textures (Sambalpuri ikat, Bomkai borders), kansa (bell-metal) gold, temple-stone warmth, linen paper.

## 1.2 Colour system (contrast already verified — keep these exact values)

### Light theme

| Token | Hex | Use | Contrast |
|---|---|---|---|
| bg | #FAF6EF | App background (warm ivory) | — |
| surface | #FFFFFF | Cards, sheets, inputs | — |
| surfaceSunken | #F3EDE4 | Grouped list backgrounds, skeletons base | — |
| border | #E5DDD2 | Hairline dividers, input borders (decorative only) | — |
| ink | #1F1A17 | Primary text, headings | 16.0 : 1 on bg |
| ink2 | #5A524B | Secondary text, labels | 7.1 : 1 on bg |
| ink3 | #6F655C | Tertiary text, placeholders, timestamps | 5.3 : 1 on bg |
| primary (Sambalpuri maroon) | #7B1E2E | Primary buttons, active tabs, key links, selected chips | 9.4 : 1 on bg |
| onPrimary | #FFFFFF | Text/icons on primary | 10.2 : 1 |
| primarySoft | #F4E4E2 | Selected chip bg, primary tinted surfaces | maroon text 8.2 : 1 |
| accent (kansa gold) | #A67C2E | Decorative only: ratings stars, motifs, badges' icon, dividers in borders. NEVER for body text (3.5 : 1) | — |
| accentText | #8A6420 | When gold must be text (e.g., "Ready-date champion" label) | 5.0 : 1 on bg |
| accentSoft | #F3E7CF | Badge backgrounds, highlight banners | ink 14 : 1 |
| info (ikat indigo) | #24365A | Info states, links in long text, status "in progress" | 11.1 : 1 |
| success | #2E6A4C | Ready / completed / verified | 5.9 : 1 |
| warning | #8F5A00 | Due soon / revised date | 5.4 : 1 |
| error | #B42318 | Errors, overdue, destructive | 6.1 : 1 |

Each status also gets a *Soft tint (≈10% on white) for pills/backgrounds — compute and verify ≥ 4.5 : 1 for the status text on it.

### Dark theme (designed, not inverted)

| Token | Hex |
|---|---|
| bg | #151210 |
| surface | #1F1A17 |
| surfaceSunken | #191513 |
| border | #3A322C |
| ink | #F3EDE4 (16.0 : 1) |
| ink2 | #B8AEA3 (8.6 : 1) |
| ink3 | derive, must be ≥ 4.5 : 1 on bg |
| primary | #E59AA3 (8.4 : 1) with onPrimary #151210 (8.4 : 1) |
| accent | #D9B26A (9.4 : 1 — usable as text in dark) |
| status colours | lighten each until ≥ 4.5 : 1 on #151210; verify |

### Colour rules

- 60-30-10: ~60% ivory/surface, ~30% ink text & neutrals, ≤10% maroon. Gold appears in small touches only (stars, badges, motif lines). If a screen looks "red", you used too much maroon.
- One primary action per screen in maroon. Secondary actions = outlined/ghost in ink.
- Status is never colour-only: always text + icon.
- Write a unit test test/design/contrast_test.dart that computes WCAG contrast for every text/background token pair in both themes and fails below 4.5 : 1 (3 : 1 allowed only for ≥ 24 px text and for non-text UI like icons/borders).
- No pure black #000 or pure white backgrounds for the app canvas.

## 1.3 Typography

| Role | Font (Google Fonts, bundled as assets — not fetched at runtime) |
|---|---|
| Display / headings (Latin) | Fraunces (variable serif; use opsz + SOFT axes for a warm, crafted feel; weight 500–600) |
| UI / body (Latin) | Plus Jakarta Sans (400, 500, 600, 700) |
| Odia script | Noto Sans Oriya (400, 500, 600, 700) — used for ALL Odia text incl. headings (no Odia in Fraunces) |
| Devanagari (Hindi) | Noto Sans Devanagari (400, 500, 600, 700) |
| Numbers (prices, dates, OTP) | Plus Jakarta Sans with FontFeature.tabularFigures() |

Bundle fonts in packages/design_system/assets/fonts/ (subset if possible) so the app works offline and loads instantly. Configure fontFamilyFallback so mixed-script strings (e.g., "Blouse ବ୍ଲାଉଜ") render correctly.

### Type scale (sp, line-height)

| Token | Size / Line | Weight | Font |
|---|---|---|---|
| display | 32 / 40 | 600 | Fraunces |
| h1 | 26 / 34 | 600 | Fraunces |
| h2 | 22 / 30 | 600 | Fraunces |
| h3 | 18 / 26 | 600 | Plus Jakarta Sans |
| bodyLg | 17 / 26 | 400 | Plus Jakarta Sans |
| body | 15 / 22 | 400 | Plus Jakarta Sans |
| bodySm | 13 / 20 | 400 | Plus Jakarta Sans |
| label | 14 / 20 | 600 | Plus Jakarta Sans |
| caption | 12 / 16 | 500 | Plus Jakarta Sans |
| price | 18 / 24 | 700, tabular | Plus Jakarta Sans |
| overline | 11 / 16 | 600, +0.6 letter-spacing, uppercase (Latin only — never uppercase Odia/Hindi) | Plus Jakarta Sans |

Script adjustments: for Odia and Devanagari, multiply line-height by 1.2 (stacked vowel signs clip otherwise) and use +1 sp on bodySm/caption. Implement as a locale-aware TextTheme builder, not per-widget hacks. Max line length for paragraphs ≈ 60–70 characters. Headings in sentence case. Never more than 3 sizes on one screen.

## 1.4 Spacing, shape, elevation, iconography

- Spacing scale (dp): 2, 4, 8, 12, 16, 20, 24, 32, 40, 56. Screen side padding 20. Card inner padding 16. Section gap 32.
- Radius: sm 8 (chips, inputs), md 14 (cards), lg 20 (sheets, large cards, image tiles), full (pills, avatars).
- Elevation: prefer no shadows; use surface vs bg contrast + hairline border. When needed: one soft shadow token 0 6 24 rgba(31,26,23,0.06). Bottom sheets: shadow + 1 dp top border.
- Icons: one outline icon set only (Phosphor or Lucide via a maintained Flutter package — justify in DECISIONS.md), 1.75 px stroke, 20/24 dp sizes. No mixed icon styles. No emoji in UI.
- Imagery: partner work photos are the hero. Aspect ratios 4:5 (gallery), 16:9 (cover), 1:1 (avatars). Always rounded lg, subtle 1 dp inner border on light images.
- Motif: create ONE subtle ikat-inspired pattern (vector/CustomPainter, 4–6% opacity, maroon/gold) for splash, onboarding, empty states and the top of the partner profile. Never behind text blocks.

## 1.5 Motion & feel (apply Emil Kowalski rules, translated to Flutter)

| Token | Duration | Curve | Use |
|---|---|---|---|
| micro | 120 ms | Curves.easeOutCubic | press states, toggles, checkbox |
| standard | 200 ms | Cubic(0.2, 0, 0, 1) | chips, tabs, small reveals |
| emphasis | 280 ms | Cubic(0.32, 0.72, 0, 1) (drawer curve) | bottom sheets, dialogs, page-level reveals |
| exit | ~80% of the entrance duration | same curve | dismissals |
| spring (sheets drag) | — | SpringDescription(mass:1, stiffness: 400, damping: 36) | drag-to-dismiss |

Rules:

- Never Curves.easeIn for UI entering the screen. Keep UI animations ≤ 300 ms. Exits faster than entrances.
- Press feedback on every tappable: scale to 0.97 in micro + haptic selectionClick on key actions only (booking confirm, status change, OTP success) — not on every tap.
- Hero transition: partner card image → partner profile cover → photo viewer.
- Skeleton shimmer (subtle, surfaceSunken → surface, 1.2 s loop) for every loading list/card. No lone spinners except inside buttons.
- Respect MediaQuery.disableAnimationsOf(context): replace movement with instant or opacity-only changes.
- Page transitions: Android predictive-back compatible; shared-axis (horizontal) for forward navigation, fade-through for tab switches.
- Target 60 fps on a low-end device. Avoid Opacity widget animations on big subtrees (use FadeTransition), avoid saveLayer/blur, cache images at display size.

## 1.6 Voice & UX writing (feed to impeccable's ux-writing reference)

- Warm, short, plain. "Ready by Fri, 12 Dec" not "Estimated completion date".
- Buttons are verbs: "Book visit", "Send quote", "Mark ready".
- Errors say what happened + what to do: "Couldn't upload the photo. Check your internet and try again."
- Empty states invite action with a single button.
- Every string lives in ARB files (en, or, hi). Mark machine-translated Odia/Hindi with @description: "TODO(l10n-review)".

## 1.7 What to build in this section

### A. Repository & tooling

- Monorepo (Dart pub workspaces or melos): apps/customer, apps/partner, apps/admin (Flutter web), packages/core, packages/design_system, packages/l10n, supabase/.
- Flavors: dev, staging, prod for both mobile apps (separate app IDs, icons with a dev badge, --dart-define-from-file env).
- Strict analysis (very_good_analysis or flutter_lints + extras), dart format enforced, pre-commit hook.
- GitHub Actions: analyze, test (incl. golden tests), build dev APKs (--split-per-abi), artifact upload.
- CLAUDE.md (conventions, commands, skill usage rules), docs/PLAN.md, docs/PROGRESS.md, docs/DECISIONS.md, docs/EDGE_CASES.md.

### B. packages/design_system

- AppColors / AppTypography / AppSpacing / AppRadius / AppMotion as ThemeExtensions with lerp (smooth theme switches).
- AppTheme.light(locale) / AppTheme.dark(locale) building full Material 3 ThemeData from tokens (no default purple anywhere — audit every Material component's colour slot).
- Components (each with: all states — default, pressed, focused, disabled, loading, error; light/dark; 3 languages; 1.0× and 2.0× text scale): AppButton (primary/secondary/ghost/destructive/icon, loading), AppTextField (label, helper, error, ₹ prefix, unit suffix, char counter), OtpField (6 boxes, paste support, auto-advance, backspace behaviour, SMS-style autofill off), AppChip / FilterChipRow (scrollable, selected state), PartnerCard (cover, name, area, rating, on-time badge, from-price, verified tick), ServicePriceRow, PriceListSection, StatusPill, StatusTimeline (vertical stepper with dates, current step emphasised, revised-date marker), ReadyDateBadge, OrderCard, RatingStars (display + input), ReviewCard, PhotoGrid + PhotoViewer (pinch-zoom, swipe-down dismiss, hero), MeasurementField (value + unit, range validation), BodyDiagram (tap a hotspot → focus field) — static placeholder diagram is OK this section, QuantityStepper, KgInput, AreaPicker (bottom sheet + search), LanguageSwitcher, AppBottomSheet (drag handle, spring), AppDialog, AppToast (top, auto-dismiss, action), EmptyState (motif + title + body + action), ErrorState (retry), OfflineBanner, Skeleton primitives (line, box, card, list), SectionHeader, SettingsTile, AppBottomNav (4 tabs, label always visible), AppTopBar (large-title collapse on scroll).
- Widget gallery app (apps/gallery or a debug route in customer app): every component, every state, theme + locale + text-scale toggles. This is how I review the design.

### C. packages/l10n

ARB setup for en, or, hi with ~40 seed strings used by the gallery; Indian number formatting helper (₹1,23,456), IST date helpers ("Fri, 12 Dec", "Today", "Tomorrow"), measurement unit helpers (store mm, show in/cm).

### D. packages/core (only scaffolding this section)

Env/config loader, logger (no PII), error types, result type, Supabase client provider (Riverpod), connectivity provider.

### E. App shells

Customer & partner apps: splash (motif, brand wordmark set in Fraunces), language picker, and an empty home with bottom nav — all using the design system. App icons + adaptive icons + splash via flutter_native_splash (ivory bg, maroon mark).

### F. Local Supabase

supabase init, supabase start documented, an app_config table (min_version, maintenance_mode) + RLS (read-only public) + a migration + one SQL test, so later sections have a working base.

## 1.8 Edge cases this section MUST handle (add each to docs/EDGE_CASES.md with test names)

- Odia/Hindi glyph clipping (matras cut off) at every type size — golden tests prove it doesn't happen.
- Mixed-script strings render with correct fallback fonts.
- System font scale 200%: no overflow, no clipped buttons; long labels wrap or truncate with tooltip; bottom nav labels still readable.
- Very long shop names / prices (₹1,00,000+) / Odia words in chips and cards.
- Dark mode: every component designed, contrast test passes; images not inverted.
- Reduced motion setting: all animations degrade gracefully.
- Low-end device: gallery scrolls at 60 fps (profile mode check, document results).
- Tiny (360×640) and large (412×915, foldable unfolded) screens; split-screen; landscape doesn't break.
- Fonts must load offline (bundled), no flash of fallback font on cold start.
- OTP field: paste of 6 digits, paste with spaces, non-digits ignored, backspace on empty box moves back.
- TalkBack: every icon button has a semantic label; status pills read as "Status: Ready".
- Tap targets ≥ 48 dp even when visual size is smaller.
- Theme switch at runtime animates without jank (ThemeExtension lerp).
- Locale switch at runtime updates all text without app restart.
- RTL is not needed, but no layout should assume LTR in a way that breaks Directionality tests.

## 1.9 Definition of done for Section 1

- [ ] PRODUCT.md and DESIGN.md written via impeccable, reflecting this brief.
- [ ] All tokens implemented; contrast test passes in both themes.
- [ ] Every component in the gallery with all states; golden tests for light/dark × en/or/hi × 1.0/2.0 text scale.
- [ ] /impeccable audit run on the gallery → issues fixed → /impeccable polish run.
- [ ] taste-skill final checklist passed for the gallery and app shells.
- [ ] Emil review-animations run on all motion code → findings table pasted into docs/DECISIONS.md and fixed.
- [ ] flutter analyze zero issues, all tests green, CI green.
- [ ] Dev APKs for customer + partner build and launch to the splash → language → empty home.
- [ ] Performance note: frame timings from a profile run on a low-end emulator profile.
- [ ] docs/PROGRESS.md updated; list of questions for me before Section 2.

Process: First reply with (1) your plan for this section, (2) any questions, (3) two small variations you'd consider within this palette (e.g., maroon-forward vs. ivory-and-gold-forward) shown as a gallery screenshot after the tokens are built — then wait for my pick before building all components.

Do not start Section 2 (database & backend) until I say so.

---

## Notes recorded during planning (2026-11-30)

- Contrast check: all stated ratios verified. Found: accentText #8A6420 on accentSoft #F3E7CF = 4.37 : 1 (fails 4.5). Badges on accentSoft use ink text + gold icon instead.
- Section 1 order agreed: PLAN.md now covers architecture/structure; full schema SQL deferred to Section 2.
- Palette variations shown as an HTML mock (before Flutter tokens were built) at the user's request. User picked A · Maroon-forward.
- AppToast renders as a bottom Material snackbar (user confirmed), not a top toast.
