# GetYourServices — working rules

Tailoring & garment-care marketplace for Bhubaneswar. Flutter monorepo (Android-first) + Supabase.

- Full spec: `docs/SPEC.md`. Current section brief: `docs/sections/SECTION_<n>.md`. Product truth: `PRODUCT.md`. Visual system: `DESIGN.md` (written at the end of Section 1).
- Work section by section. Never start the next section until the user says so.

## How to work

- Plan first; ask, don't assume. Never silently invent business rules. Put all questions in one message.
- After every section/milestone: all tests green, `flutter analyze` zero issues, update `docs/PROGRESS.md` (done / next / known issues), then stop for review.
- Living docs: `docs/PLAN.md`, `docs/PROGRESS.md`, `docs/DECISIONS.md` (every non-obvious decision + why, every dependency justified, every skill-vs-brief conflict), `docs/EDGE_CASES.md` (each edge case: status + test name).
- Write tests as you go, not at the end.
- No secrets in code: `.env*` files are git-ignored; pass config with `--dart-define-from-file`. Keep `.env.example` current.
- Prefer boring, proven packages; check last publish date; no abandoned packages.
- Every database change is a migration in `supabase/migrations/`. Never edit a live DB by hand. RLS on every table, default deny, with tests.
- No hard-coded user-facing strings: everything goes in ARB files (en, or, hi). Machine translations get `@description: "TODO(l10n-review)"`.
- Money is integer paise. Timestamps are UTC `timestamptz`, shown in IST. Measurements are stored in mm.
- Body measurements, photos, phone numbers: never in logs, notifications or analytics.

## Design rules (Section 1 brief wins on colour, fonts, brand)

- Tokens only: `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppMotion` ThemeExtensions from `packages/design_system`. No raw hex, sizes or durations in app code.
- Chosen variation: **A · Maroon-forward**. Maroon ≤ 10% of a screen; one maroon primary action per screen; gold is decorative only (use `accentText` when gold must be text).
- Status is never colour-only: text + icon. Tap targets ≥ 48 dp. Must survive 200% font scale in all 3 languages.
- Odia and Hindi use Noto Sans Oriya / Noto Sans Devanagari with ×1.2 line height. Never uppercase Odia/Hindi.
- Motion: tokens only, ≤ 300 ms, exits faster than entrances, never `Curves.easeIn` for entering UI, respect `MediaQuery.disableAnimationsOf`.
- Material 3 governs structure and behaviour (Android conventions, predictive back, edge-to-edge insets); brand comes through theming.

## Skills to use

- `impeccable` — shape before each component group; audit + polish at section end. Launcher: `.claude/skills/impeccable/scripts/impeccable`.
- `design-taste-frontend` — anti-generic rules + final checklist on components and gallery.
- `emil-design-eng`, `animate`, `review-animations` — every motion decision; review all motion code before finishing.
- `dart-flutter:*` — all Flutter/Dart code, tests, l10n, routing.
- `supabase`, `supabase-postgres-best-practices` — every schema, RLS policy, migration, Edge Function.
- These design skills are web-oriented: translate (cubic-bezier → `Cubic`, CSS vars → ThemeExtension, hover → pressed/focused, prefers-reduced-motion → `MediaQuery.disableAnimationsOf`) and record translations in DECISIONS.md.

### Installing the skills (not committed; versions pinned in `skills-lock.json`)

```sh
npx skills add Leonxlnx/taste-skill
npx skills add emilkowalski/skills
npx skills add supabase/agent-skills
npx impeccable install          # project scope; wires the design hook
# Flutter/Dart: Claude Code plugin  /plugin install dart-flutter@dart-flutter
```

The Impeccable hook only scans web files (.html/.css/.tsx…), so it rarely fires on Dart. Design checks here are the golden screenshots, the contrast test and manual Impeccable audits.

## Commands

Filled in as tooling lands — see the Commands section of `docs/PLAN.md`.
