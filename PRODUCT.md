# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

- **Customers (primary):** women aged 22–50 in Bhubaneswar, Odisha, plus families and working professionals. They need clothes stitched, altered, laundered or embroidered, or fabric bought. Today they phone or visit shops without knowing the price or ready date, and they re-explain measurements at every shop.
- **Partners:** owners of neighbourhood tailoring, alteration, laundry/dry-clean, embroidery (aari/zari) and fabric/handloom shops. Many are not tech-savvy and read Odia first. They use the app one-handed in a busy shop.
- **Partner staff:** work at a shop and update orders. They cannot change prices or see the shop's fee.
- **Our team (admin, support):** verify partners, handle disputes, record shops' monthly fees. They use a web panel.

## Product Purpose

Dwaartak is a two-sided marketplace for clothing services in Bhubaneswar. Customers discover, compare and book local shops, see real price lists, save family measurements, track orders and get a promised ready date. Partners get a free digital order book, customer measurement records, WhatsApp updates and new customers. The business earns a flat ₹99 a month from each shop (from the month after it goes live; no commission on orders), paid by UPI and recorded by the team.

Success for customers: "Know the price before you go, know the date it'll be ready, and never re-explain your measurements."
Success for partners: "A digital order book + new customers for ₹99 a month. No commission on your orders."

## Positioning

- Real, partner-published price lists before booking, not "call for price".
- A ready-date promise with an on-time record shown on each shop's profile (after 5 orders), with every revision logged with a reason.
- Versioned family measurement sets that the customer owns and shares with a shop for one order at a time.
- Hand-off: fabric reserved at one shop can be sent to the customer's tailor at another, and a tailor can subcontract embroidery, all shown as one timeline.
- Local first: Bhubaneswar localities, Odisha handlooms (Sambalpuri, Bomkai, Kotpad, Khandua), English, Odia and Hindi.

## Operating Context

- Three order flows: custom orders (stitching, embellishment; quote-based, 5–15 days), quick jobs (alteration, laundry; fixed price list, 1–3 days), catalogue (fabric; reserve, then collect or hand off).
- Payment v1 is pay at shop / on delivery (cash or UPI to the partner). The app records amounts but never processes money.
- Notifications: WhatsApp utility templates (opt-in only), push, in-app inbox. No SMS.
- Devices: low-end Android phones (around ₹8,000), slow 2G/3G networks, offline periods.
- Partner shops: noisy counters, one-handed use, tags and notebooks for measurements.

## Capabilities and Constraints

- Apps: customer (Android), partner (Android; owner, staff and later delivery modes), admin (Flutter web).
- Android-first (minSdk 23). Code is iOS-ready, but iOS is out of scope for v1; design follows Android conventions (Material patterns, predictive back) and an iOS pass happens when iOS is in scope.
- Auth: email OTP at launch; WhatsApp OTP later.
- No Google Maps SDK in v1; fixed areas list plus optional coordinates.
- Out of scope v1: online payments, iOS release, delivery-agent mode, ready-made/rental, multi-branch partners, in-app chat, AI measurement, other cities.
- Full product spec: docs/SPEC.md. Section briefs: docs/sections/.

## Brand Commitments

- Name: Dwaartak.
- Logo: a designer is making one. Until it arrives, use a temporary wordmark and app mark, built so they can be swapped without touching screens.
- Voice: warm, short, plain. Buttons are verbs ("Book visit", "Send quote", "Mark ready"). Errors say what happened and what to do. Dates read like "Ready by Fri, 12 Dec".
- Feeling: a handloom boutique that happens to be an app. Calm, warm, trustworthy, quietly premium. Not a discount app, flashy fintech or generic SaaS template.
- Anti-references: purple-gradient AI apps, Urban Company clones, neon delivery apps, glassmorphism, emoji-heavy UIs, stock-photo heroes.
- Binding visual constraints (palette, fonts, type scale, spacing, motion tokens) are pinned in docs/sections/SECTION_1.md §1.2–1.5; the chosen variation is A · Maroon-forward.

## Evidence on Hand

- No partner shops are signed up yet and there are no real work photos, reviews, ratings or on-time records.
- All designs use clearly labelled placeholders. Never invent shop names presented as real, testimonials, ratings, order counts or statistics.
- No logo files yet.

## Product Principles

1. Certainty first: price and ready date are visible before the customer commits, and changes are explained.
2. The customer owns their measurements; sharing is explicit, per order, and revocable.
3. Make the app the partner's best order book, so staying on-platform is worth more than leaving it.
4. Odia-first and low-literacy-friendly on the partner side; nothing assumes English or tech confidence.
5. Built for cheap phones and bad networks: fast, offline-tolerant, never a blank screen.

## Accessibility & Inclusion

- WCAG AA contrast; minimum 48 dp tap targets; system font scaling up to 200% without overflow.
- TalkBack labels on every icon; status never shown by colour alone (always text plus icon).
- Three languages (English, Odia, Hindi) with script-appropriate fonts and line heights; machine translations marked for native-speaker review.
- Partner "simple mode": large buttons, fewer fields, Odia-first labels, voice notes.
- Body measurements and photos are sensitive: never in notifications, logs or analytics.
