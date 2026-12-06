---
name: Dwaartak
description: Book trusted local tailors, laundries and fabric shops in Bhubaneswar. A handloom boutique that happens to be an app.
colors:
  sambalpuri-maroon: "#7B1E2E"
  maroon-wash: "#F4E4E2"
  kansa-gold: "#A67C2E"
  kansa-gold-text: "#8A6420"
  gold-wash: "#F3E7CF"
  linen-ivory: "#FAF6EF"
  surface-white: "#FFFFFF"
  sunken-linen: "#F3EDE4"
  thread-border: "#E5DDD2"
  lamp-black-ink: "#1F1A17"
  ink-secondary: "#5A524B"
  ink-tertiary: "#6F655C"
  indigo-info: "#24365A"
  leaf-success: "#2E6A4C"
  turmeric-warning: "#8F5A00"
  vermilion-error: "#B42318"
  night-bg: "#151210"
  night-surface: "#1F1A17"
  night-border: "#3A322C"
  night-ink: "#F3EDE4"
  night-maroon: "#E59AA3"
  night-gold: "#D9B26A"
typography:
  display:
    fontFamily: "Fraunces, Noto Sans Oriya, Noto Sans Devanagari"
    fontSize: "32sp"
    fontWeight: 600
    lineHeight: "40sp"
  headline:
    fontFamily: "Fraunces"
    fontSize: "26sp"
    fontWeight: 600
    lineHeight: "34sp"
  title:
    fontFamily: "Fraunces"
    fontSize: "22sp"
    fontWeight: 600
    lineHeight: "30sp"
  subtitle:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "18sp"
    fontWeight: 600
    lineHeight: "26sp"
  body:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "15sp"
    fontWeight: 400
    lineHeight: "22sp"
  body-small:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "13sp"
    fontWeight: 400
    lineHeight: "20sp"
  label:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "14sp"
    fontWeight: 600
    lineHeight: "20sp"
  caption:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "12sp"
    fontWeight: 500
    lineHeight: "16sp"
  price:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "18sp"
    fontWeight: 700
    lineHeight: "24sp"
    fontFeature: "tnum"
  overline:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "11sp"
    fontWeight: 600
    lineHeight: "16sp"
    letterSpacing: "0.6sp"
rounded:
  sm: "8dp"
  md: "14dp"
  lg: "20dp"
  full: "999dp"
spacing:
  s2: "2dp"
  s4: "4dp"
  s8: "8dp"
  s12: "12dp"
  s16: "16dp"
  s20: "20dp"
  s24: "24dp"
  s32: "32dp"
  s40: "40dp"
  s56: "56dp"
  screen: "20dp"
  card: "16dp"
  section: "32dp"
  content-max-width: "600dp"
  min-touch: "48dp"
components:
  button-primary:
    backgroundColor: "{colors.sambalpuri-maroon}"
    textColor: "{colors.surface-white}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    padding: "0 24dp"
    height: "48dp"
  button-secondary:
    backgroundColor: "{colors.surface-white}"
    textColor: "{colors.lamp-black-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    padding: "0 24dp"
    height: "48dp"
  card:
    backgroundColor: "{colors.surface-white}"
    rounded: "{rounded.md}"
    padding: "16dp"
  input:
    backgroundColor: "{colors.surface-white}"
    textColor: "{colors.lamp-black-ink}"
    typography: "{typography.body}"
    rounded: "{rounded.sm}"
    height: "56dp"
  chip:
    backgroundColor: "{colors.surface-white}"
    textColor: "{colors.lamp-black-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.sm}"
    height: "48dp"
  chip-selected:
    backgroundColor: "{colors.sambalpuri-maroon}"
    textColor: "{colors.surface-white}"
  nav-bar:
    backgroundColor: "{colors.surface-white}"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.caption}"
  nav-bar-active:
    backgroundColor: "{colors.maroon-wash}"
    textColor: "{colors.sambalpuri-maroon}"
---

# Design System: Dwaartak

The Flutter source of truth is `packages/design_system` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppMotion` ThemeExtensions). This file describes those tokens and how to use them; when the two disagree, the code wins and this file gets fixed. Binding values come from `docs/sections/SECTION_1.md` §1.2–1.5 (variation **A · Maroon-forward**).

## Overview

**Creative North Star: "The Handloom Boutique"**

The app should feel like stepping into a calm, well-kept handloom shop in Bhubaneswar: linen-paper light, warm wood-and-stone neutrals, one confident maroon thread running through it, and kansa (bell-metal) gold used only as trim. Nothing shouts. Prices, ready dates and measurements are set out plainly, like a good shopkeeper writing in an order book: quietly premium because it is careful, not because it is decorated.

Density is relaxed but not sparse. Screens are built from hairline-bordered surfaces on an ivory ground, with generous 20 dp side margins and 32 dp between sections. Structure and behaviour are Material 3 (navigation bar, bottom sheets, snackbars, predictive Back, edge-to-edge); the brand comes through colour, type, shape and one textile pattern, the Dwaartak Weave. Odia and Hindi are first-class: their scripts get their own Noto faces, taller lines and no uppercase.

What it is not: a discount app, a flashy fintech, a generic SaaS template, a purple-gradient AI app, an Urban Company clone, a neon delivery app, glassmorphism, emoji-heavy UI or stock-photo heroes.

**Key Characteristics:**
- Ivory ground, white surfaces, hairline thread-coloured borders; no drop-shadow cards.
- Maroon is rare and meaningful: one primary action per screen, selection, the active tab.
- Gold is trim, never a button; when it must be text it uses the darker `kansa-gold-text`.
- Fraunces (a warm serif) for headings only; Plus Jakarta Sans for everything people read and tap.
- One textile pattern, the **Dwaartak Weave** (brand guide §7): a stepped diamond tiled seamlessly, `primarySoft` on the page background, 5–12 % visual prominence, on empty states and other quiet surfaces, never behind text. The splash shows symbol, wordmark and tagline only.
- Motion is short, eased-out and skippable; Remove animations turns it off.

## Colors

A warm, low-saturation palette of linen, stone and lamp-black ink, carried by one deep maroon and touched with bell-metal gold. Dark theme is designed, not inverted: a near-black warm brown with a softened rose-maroon and lighter gold.

### Primary
- **Sambalpuri Maroon** (#7B1E2E; dark #E59AA3): the primary action, selected chips, the active navigation item, focused field borders and the brand mark. White text on it.
- **Maroon Wash** (#F4E4E2; dark #3F2E2D): the active-tab pill, selected-row tint and soft highlights behind maroon content.

### Secondary
- **Kansa Gold** (#A67C2E; dark #D9B26A): decorative only: small ornaments, the verified tick's ring. Never a fill for a control.
- **Kansa Gold Text** (#8A6420; dark #D9B26A): the only gold allowed as text (it passes 4.5:1 on ivory).
- **Gold Wash** (#F3E7CF; dark #392F23): background for "ready" style highlights and badges that pair with gold.

### Status
- **Indigo Info** (#24365A), **Leaf Success** (#2E6A4C), **Turmeric Warning** (#8F5A00), **Vermilion Error** (#B42318), each with a soft wash for pill backgrounds. Status always pairs colour with an icon and words.

### Neutral
- **Linen Ivory** (#FAF6EF; dark #151210): the screen background.
- **Surface White** (#FFFFFF; dark #1F1A17): cards, sheets, fields, the navigation bar.
- **Sunken Linen** (#F3EDE4; dark #191513): wells, skeletons, photo placeholders.
- **Thread Border** (#E5DDD2; dark #3A322C): every hairline: cards, fields, chips, dividers.
- **Lamp-black Ink** (#1F1A17; dark #F3EDE4): primary text. **Ink secondary** (#5A524B) for supporting text, **ink tertiary** (#6F655C) for hints and metadata.

### Named Rules
**The One Thread Rule.** Maroon covers no more than about 10 % of any screen, and each screen has at most one maroon primary action. Its rarity is what makes it mean "this is the thing to do".

**The Trim, Not Cloth Rule.** Gold is decoration. It never fills a button or carries body text; when gold must be read, use `kansa-gold-text`.

**The Never Colour Alone Rule.** Every status (order states, errors, ratings) shows an icon and words as well as colour. TalkBack reads pills as "Status: Ready".

## Typography

**Display Font:** Fraunces (headings in Latin script)
**Body Font:** Plus Jakarta Sans
**Odia / Hindi:** Noto Sans Oriya / Noto Sans Devanagari for every role in those languages

**Character:** Fraunces brings the warmth of a printed shop sign; Plus Jakarta Sans is clean, friendly and very legible at small sizes on cheap screens. All fonts are bundled, so nothing changes between online and offline or on first launch.

### Hierarchy
- **Display** (Fraunces 600, 32/40 sp): one per screen at most: splash wordmark, big welcome titles.
- **Headline** (Fraunces 600, 26/34 sp): large top-bar titles.
- **Title** (Fraunces 600, 22/30 sp): section and sheet titles.
- **Subtitle** (Jakarta 600, 18/26 sp): card titles, shop names.
- **Body** (Jakarta 400, 15/22 sp; large 17/26): all reading text.
- **Body small** (Jakarta 400, 13/20 sp): supporting lines, hints, values in settings rows.
- **Label** (Jakarta 500, 14/20 sp): field labels, chips, tabs.
- **Title** (Jakarta 600, 14/20 sp): short emphasised titles in cards and lists (shop name, order title, list prices).
- **Button** (Jakarta 600, 14/20 sp): button text.
- **Tracking** (Latin only; Odia and Hindi always 0): display −0.5, h1 −0.35, h2 −0.2, small +0.1, caption +0.3, uppercase overline +1.0.
- **Caption** (Jakarta 500, 12/16 sp): navigation labels, timestamps.
- **Price** (Jakarta 700, 18/24 sp, tabular figures): every rupee amount, date and OTP digit that must line up.
- **Overline** (Jakarta 600, 11/16 sp, +0.6 tracking, uppercase in English only).

### Named Rules
**The Script Respect Rule.** Odia and Hindi use their Noto face for every role, with line height ×1.2 and +1 sp on body-small and caption so stacked vowel signs never clip. Never uppercase or letter-space them.

**The Grows-With-You Rule.** All sizes are sp and follow the system font size. Every screen must survive 200 % text in all three languages: wrap or move content under its label rather than clipping or ellipsizing it into nothing.

## Layout

A single column on phones with 20 dp side margins, 16 dp inside cards and 32 dp between sections, on a 2/4/8 dp rhythm (2, 4, 8, 12, 16, 20, 24, 32, 40, 56). Lists and forms stop at 600 dp wide and centre on wider windows (landscape, tablets, unfolded foldables). Navigation is a bottom bar with four always-labelled tabs on compact widths and a navigation rail from 600 dp. Layout is edge-to-edge with system insets applied; nothing sits under the status bar, gesture bar or keyboard. Every touch target is at least 48 × 48 dp even when it looks smaller. Layouts use start/end (directional) alignment, never left/right.

## Elevation & Depth

Flat and tonal. Material elevation and surface tint are switched off everywhere (`elevation: 0`, transparent tint), so no Material purple can leak in. Depth comes from three layers: ivory background, white surface with a hairline thread border, and sunken linen for wells. The only shadow is a very soft, warm one (`#1F1A17` at 6 %) under floating things such as bottom sheets and snackbars; the scrim behind them is ink at 40 % (60 % in dark).

### Named Rules
**The Hairline, Not Shadow Rule.** Cards and fields are separated by a 1 dp thread border, never by a drop shadow. A shadow means "this is floating above the page" and nothing else.

## Shapes

Softly rounded, never pill-everything. Fields, chips and small controls use 8 dp corners; cards and photos 14 dp; bottom sheets and large containers 20 dp. Buttons and the active-tab indicator are full stadiums, the one place the shape is completely round. Borders are always 1 dp thread colour; a focused field thickens to 1.5 dp maroon. The Dwaartak Weave (one stepped diamond per 160 dp tile, drawn in code) is the only ornament; never a frame or a background behind text.

## Components

Calm and sure-handed: soft corners, hairline borders, no loud shadows, and a small confident response when pressed (scale to 0.97, 120 ms ease-out).

### Buttons
- **Shape:** stadium (fully rounded), 48 dp tall, 24 dp side padding, label style.
- **Primary:** Sambalpuri Maroon fill, white label. One per screen.
- **Secondary:** white with a thread border and ink label. **Ghost:** text only. **Destructive:** vermilion.
- **States:** pressed scales to 0.97; focused shows a 2 dp maroon focus ring; disabled drops to an ink-tertiary label on sunken linen; loading swaps the label for a small spinner and keeps the width.

### Chips
- **Style:** white, thread border, 8 dp corners, 48 dp touch height, label style.
- **Selected:** light theme: maroon fill with white label; dark theme: rose-tinted maroon wash with a maroon border and label (a full maroon fill would be the brightest thing on a dark screen). Selection is a fill-versus-outline change, not a hue change, and is announced as selected. Filter rows scroll horizontally.

### Cards / Containers
- **Corner Style:** 14 dp.
- **Background:** surface white on linen ivory.
- **Shadow Strategy:** none (see The Hairline, Not Shadow Rule).
- **Border:** 1 dp thread border.
- **Internal Padding:** 16 dp.

### Inputs / Fields
- **Style:** white fill, 1 dp thread border, 8 dp corners, label above, helper or error text below.
- **Focus:** border becomes 1.5 dp maroon.
- **Error / Disabled:** vermilion border with an icon and a sentence that says what to do; disabled fades to sunken linen. Rupee prefix and unit suffix (cm / in / kg) sit inside the field; measurements are stored in mm.

### Navigation
- **Bottom bar:** white, four tabs, icon over a caption label that is always visible. Active tab: maroon icon and label on a maroon-wash stadium. From 600 dp it becomes a navigation rail.
- **Top bar:** large Fraunces title that collapses into the toolbar on scroll, with a hairline appearing underneath.
- **Back:** system Back and predictive Back always work; on a non-first tab, Back returns to the first tab before leaving the app.

### Status Pill and Timeline (signature)
Order status reads as a pill with an icon and words on the status wash colour. The timeline is a vertical stepper: done steps solid, the current step emphasised in maroon, a revised ready date carries a turmeric date-revised icon and the word "revised" after the date ("Ready by Tue, 9 Dec · revised").

### Feedback
Snackbars (bottom, floating, 4 s; 7 s with an action) for transient messages; empty states pair a small patch of the Weave with a title, one line and one action; skeletons shimmer gently on sunken linen and stop when Remove animations is on.

## Do's and Don'ts

### Do:
- **Do** use tokens only: `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppMotion`. No raw hex, sizes or durations in app code.
- **Do** keep one maroon primary action per screen and keep maroon to about 10 % of the screen.
- **Do** show status as icon + words + colour.
- **Do** test every screen at 200 % text in English, Odia and Hindi, in light and dark.
- **Do** keep motion at or under 300 ms, eased out on the way in (`Cubic(0.2, 0, 0, 1)` standard, `Cubic(0.32, 0.72, 0, 1)` emphasis), exits about 20 % faster than entrances, and none at all when Remove animations is on.
- **Do** write dates as "Ready by Fri, 12 Dec" and money in rupees with lakh grouping (₹1,23,456).

### Don't:
- **Don't** use gold as a button fill or as body text (use `kansa-gold-text` when gold must be read).
- **Don't** add drop shadows to cards, or blur/glass effects anywhere.
- **Don't** uppercase or letter-space Odia or Hindi text.
- **Don't** put the Weave behind text, add gradients or extra colours to it, or use another pattern.
- **Don't** use emoji in the UI, stock-photo heroes or purple gradients.
- **Don't** use `Curves.easeIn` for anything entering the screen.
- **Don't** invent shop names, ratings, reviews or statistics presented as real; placeholders are labelled as placeholders.
