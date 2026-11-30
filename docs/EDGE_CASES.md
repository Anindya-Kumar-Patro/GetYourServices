# Edge cases

Status: **handled** (with test) · **partial** · **todo** · **deferred** (with reason).

## Section 1 (§1.8)

| # | Edge case | Status | Test |
|---|---|---|---|
| S1-1 | Odia/Hindi matras never clip at any type size | handled — ×1.2 line height; every component rendered in Odia and Hindi at 100% and 200% | `apps/gallery/test/gallery_matrix_test.dart` (`*_or_*`, `*_hi_*`) |
| S1-2 | Mixed-script strings use the right fallback font | handled — fallback chain on every style; ₹/digits/Latin PIN inside Odia & Hindi strings render in the matrix | `apps/gallery/test/gallery_matrix_test.dart` |
| S1-3 | 200% font scale: no overflow, buttons wrap, nav labels readable | handled — every page laid out full length at 200% (overflow fails the test); nav labels capped at 1.5× with a taller bar; inline icons scale to 1.6× | `apps/gallery/test/gallery_matrix_test.dart` (`*_200`) |
| S1-4 | Very long shop names, ₹1,00,000+ prices, long Odia words in chips/cards | handled — long-name / ₹1,25,000 specimens; price never wraps; verified tick kept outside ellipsized names | `apps/gallery/test/gallery_matrix_test.dart` (`cards_*`) |
| S1-5 | Dark mode designed for every component; contrast passes; images not inverted | handled — every page in dark; photo viewer always dark; images never filtered | `contrast_test.dart`, `apps/gallery/test/gallery_matrix_test.dart` (`*_dark_*`) |
| S1-6 | Reduced motion degrades gracefully | handled — durations zero via `AppMotion.of`; sheets/dialogs `AnimationStyle.noAnimation`; skeleton pulse stops; viewer snaps back | `packages/design_system/test/components/behaviour_test.dart` `skeleton_static_with_reduced_motion` |
| S1-7 | Low-end device: gallery at 60 fps (profile run) | todo — on the user's phone | |
| S1-8 | 360×640, 412×915, foldable, split-screen, landscape | todo | |
| S1-9 | Fonts load offline, no fallback flash | handled by design — fonts bundled as assets | cold-start check todo |
| S1-10 | OTP: paste 6 digits, paste with spaces, non-digits ignored, backspace moves back | handled | `packages/design_system/test/components/behaviour_test.dart` `otp_*` (5 tests) |
| S1-11 | TalkBack labels; status reads "Status: Ready" | handled — Android labeled-tap-target guideline passes on every gallery page | `packages/design_system/test/components/behaviour_test.dart` `status_pill_reads_as_status`, `apps/gallery/test/gallery_matrix_test.dart` `a11y guidelines *` |
| S1-12 | Tap targets ≥ 48 dp even when visually smaller | handled — Android tap-target guideline on every page at 100% and 200% | `apps/gallery/test/gallery_matrix_test.dart` `a11y guidelines *` |
| S1-13 | Theme switch animates without jank (ThemeExtension lerp) | partial — all extensions implement `lerp` | test todo |
| S1-14 | Locale switch updates text without restart | todo (l10n package) | |
| S1-15 | No layout assumes LTR | partial — `AlignmentDirectional`/`EdgeInsetsDirectional` used | Directionality test todo |

## Discovered while building
| # | Edge case | Status |
|---|---|---|
| D-1 | `accentText` on `accentSoft` fails contrast (4.37 : 1) | handled — rule + test |
| D-2 | Photo-placeholder caption collided with the motif border | handled — caption in a surface pill |
| D-3 | Verified tick was cut off when a long shop name ellipsized | handled — tick sits outside the text |
| D-4 | "Item · Shop" on OrderCard broke into a stray "· Sh…" line at 200% | handled — shop on its own line |
| D-5 | Inline 14 dp icons shrank to specks next to 200% text | handled — `InlineIcon` scales with text, capped 1.6× |
| D-6 | Out-of-range measurement still marked its body-diagram point done | handled — done only when in range |
| D-7 | Loading primary button looked disabled | handled — keeps enabled colours, ignores taps |
| D-8 | Area search "no results" clipped on short sheets / large text | handled — message scrolls |
