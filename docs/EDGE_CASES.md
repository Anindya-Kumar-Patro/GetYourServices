# Edge cases

Status: **handled** (with test) · **partial** · **todo** · **deferred** (with reason).

## Section 1 (§1.8)

| # | Edge case | Status | Test |
|---|---|---|---|
| S1-1 | Odia/Hindi matras never clip at any type size | partial — ×1.2 line height + even leading in `AppTypography`; Odia preview renders clean | `apps/gallery/test/preview_screens_test.dart` (Odia home); full type-scale golden todo |
| S1-2 | Mixed-script strings use the right fallback font | partial — fallback chain on every style | golden todo |
| S1-3 | 200% font scale: no overflow, buttons wrap, nav labels readable | todo | |
| S1-4 | Very long shop names, ₹1,00,000+ prices, long Odia words in chips/cards | partial — names wrap 2 lines then ellipsize; card footer wraps | golden todo |
| S1-5 | Dark mode designed for every component; contrast passes; images not inverted | partial — dark tokens + 44 dark contrast checks | `packages/design_system/test/design/contrast_test.dart` |
| S1-6 | Reduced motion degrades gracefully | partial — `AppMotion.of` zeroes durations | widget test todo |
| S1-7 | Low-end device: gallery at 60 fps (profile run) | todo — on the user's phone | |
| S1-8 | 360×640, 412×915, foldable, split-screen, landscape | todo | |
| S1-9 | Fonts load offline, no fallback flash | handled by design — fonts bundled as assets | cold-start check todo |
| S1-10 | OTP: paste 6 digits, paste with spaces, non-digits ignored, backspace moves back | todo | |
| S1-11 | TalkBack labels; status reads "Status: Ready" | partial — `StatusPill` semantics, verified-icon label, timeline step labels | semantics test todo |
| S1-12 | Tap targets ≥ 48 dp even when visually smaller | partial — theme min sizes, chips padded to 48 | test todo |
| S1-13 | Theme switch animates without jank (ThemeExtension lerp) | partial — all extensions implement `lerp` | test todo |
| S1-14 | Locale switch updates text without restart | todo (l10n package) | |
| S1-15 | No layout assumes LTR | partial — `AlignmentDirectional`/`EdgeInsetsDirectional` used | Directionality test todo |

## Discovered while building
| # | Edge case | Status |
|---|---|---|
| D-1 | `accentText` on `accentSoft` fails contrast (4.37 : 1) | handled — rule + test |
| D-2 | Photo-placeholder caption collided with the motif border | handled — caption in a surface pill |
