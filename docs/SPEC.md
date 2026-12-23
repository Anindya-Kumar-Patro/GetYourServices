# BUILD PROMPT — Tailoring & Garment-Care Marketplace (Bhubaneswar launch)

Working name: GetYourServices — replace everywhere before you start. Paste this whole prompt into Claude Code in an empty project folder. Do NOT start coding immediately — follow section 0.

## 0. HOW YOU (CLAUDE CODE) MUST WORK ON THIS PROJECT

- Plan first. Read this whole prompt. Then produce docs/PLAN.md with: architecture, folder structure, full database schema (SQL), state machines, screen list, and the milestone breakdown in section 20. Stop and ask me to approve the plan before writing app code.
- Ask, don't assume. If anything in this prompt is ambiguous or conflicts, list your questions in one message. Never silently invent business rules.
- Build in milestones (section 20). After each milestone: run all tests, run flutter analyze with zero warnings, update docs/PROGRESS.md (done / next / known issues), and stop for my review.
- Keep living docs: docs/PLAN.md, docs/PROGRESS.md, docs/DECISIONS.md (every non-obvious decision + why), docs/EDGE_CASES.md (each edge case from section 17 with status: handled / test name / deferred).
- Create CLAUDE.md at the repo root summarising conventions, commands, and the rules in this section so future sessions keep them.
- No secrets in code. Use .env files (git-ignored) + --dart-define. Provide .env.example.
- Use the installed skills: frontend-design (for every screen's visual direction), the official Flutter & Dart skills, and Supabase agent skills + supabase-postgres-best-practices (for every schema, RLS policy, migration and Edge Function).
- Prefer boring, proven packages. Justify every dependency in DECISIONS.md. No abandoned packages (check last publish date).
- Every database change = a migration file in supabase/migrations/. Never edit the live DB by hand.
- Write tests as you go (section 19), not at the end.

## 1. PRODUCT SUMMARY

A two-sided marketplace (like Luzo, but for clothing services) for Bhubaneswar, Odisha, Android-first.

Customers discover, compare and book neighbourhood tailors, alteration shops, laundries/dry cleaners, embroidery workers and fabric/handloom shops, see real price lists, save family measurements, track orders, and get a promised ready date. Partners (shops) get a free order book, customer measurement records, WhatsApp updates, and new customers. We earn a flat ₹99 a month per shop, from the month after it goes live, with no commission on orders (decided 2026-12-23; replaces the commission model).

Payment in v1 is "pay at shop / on delivery" (cash or UPI directly to the partner). The app records the amount paid but does NOT process money. (This keeps us out of payment-gateway fees and e-commerce TCS rules in v1. Design the schema so online payment can be added later without migration pain.)

Core promise to customers: "Know the price before you go, know the date it'll be ready, and never re-explain your measurements."

Core promise to partners: "A digital order book + new customers for ₹99 a month. No commission on your orders." (2026-12-23)

> **2026-12-23:** shops pay ₹99 a month instead of a commission (see DECISIONS). Where this spec says commission, read the monthly fee: admins record paid / waived months, the agreement states the fee, and nothing is invoiced per order.

## 2. USER ROLES

| Role | App | Description |
|---|---|---|
| customer | Customer app (Android) | Books services, manages family profiles & measurements |
| partner_owner | Partner app (Android) | Owns a shop (exactly one owner per shop); everything in the shop: profile, prices, catalogue, staff, statements. Sees commission but cannot change it |
| partner_manager | Partner app | Staff preset: runs the shop day to day (requests, quotes, orders, hours, prices if the owner allows); no statements, documents, agreement or staff management |
| partner_staff | Partner app | Staff preset: works orders (status, measurements, notes, photos); answers requests and sends quotes only if the owner allows |
| partner_runner | Partner app (limited mode) | Staff preset, later: only the measurement visits / pickups / drops assigned to them |
| super_admin | Admin web panel | Master admin (one for now): approve, edit, suspend and remove partners; set commission; verify badges; content; grants admin roles. Granted only by SQL, never from an app |
| support | Admin web panel | Later (schema ready, unused in v1): read-mostly; notes and messages; cannot change commission or delete data |

One phone/email can be both a customer and a partner (a tailor may also be a customer). Roles are per account, switchable in-app if both exist. A person can be staff at more than one shop and picks the shop after login. Full roles and permissions model: `docs/DECISIONS.md`, "Section 2 decisions".

## 3. SERVICE GROUPS & THE THREE ORDER FLOWS

### Groups (service_group enum)

- stitching — made-to-measure: blouse, salwar suit, lehenga, kurti, gown, kids' wear, shirt, trousers, kurta-pyjama, suit, sherwani, school uniform.
- alteration — fitting, hemming, length, zip/button, darning (rafu), saree fall & pico.
- embellishment — aari/zari/hand embroidery, mirror/stone work, latkan, dyeing, saree polishing.
- laundry — wash & fold (per kg), wash & iron, dry clean (per piece), steam press, ironing (per piece), shoe/bag cleaning, curtains/blankets.
- fabric — dress material, saree, shirting/suiting, Odisha handlooms (Sambalpuri, Bomkai, Kotpad, Khandua), lining, lace, buttons, threads.
- readymade_rental — FEATURE-FLAGGED OFF in v1; schema only.

A partner can offer multiple groups (e.g., a tailor offers stitching + alteration + embellishment).

### Flows (flow_type enum) — each service belongs to exactly one flow

- A. custom_order (stitching, embellishment): multi-stage, 5–15 days, quote-based.
- B. quick_job (alteration, laundry): fixed price list (per piece / per kg), 1–3 days.
- C. catalogue (fabric, readymade): browse items, reserve, buy/collect at shop or hand off to a tailor.

### The killer feature: Hand-off

A customer can buy/reserve fabric at Shop X and choose "Send to my tailor" (Shop Y). This creates a linked stitching order at Y with the fabric as an incoming item. Also: a stitching order can spawn an embellishment sub-order (tailor subcontracts aari work) — the customer sees one combined timeline.

## 4. TECH STACK & ARCHITECTURE

- Flutter (latest stable), Dart null-safe, Android first (minSdk 23), iOS-ready code (no Android-only APIs without abstraction).
- Monorepo (melos or Dart workspaces):
  - apps/customer — customer app
  - apps/partner — partner app (includes staff & delivery modes)
  - apps/admin — Flutter web admin panel (deploy on Cloudflare Pages free tier)
  - packages/core — models, repositories, Supabase client, state machines, validation, formatting (₹, dates, measurements)
  - packages/design_system — tokens, theme, components (section 5)
  - packages/l10n — English, Odia, Hindi strings
  - supabase/ — migrations, seed data, RLS policies, Edge Functions, tests
- State management: Riverpod (with code generation). Routing: go_router with typed routes + deep links.
- Models: freezed + json_serializable.
- Backend: Supabase (Postgres, Auth, Storage, Realtime, Edge Functions in TypeScript/Deno). Start on free tier; document what to change when moving to Pro.
- Local cache / offline: drift (SQLite) or Isar for orders, measurements, partner list; sync on reconnect.
- Images: client-side compression before upload (max 1600px long edge, ~70% JPEG/WebP), cached_network_image, Supabase Storage with signed URLs for private buckets.
- Notifications: WhatsApp Cloud API (utility templates) via Edge Function queue + Firebase Cloud Messaging (free) for in-app push. NO SMS.
- Auth: Email OTP (Supabase) at launch. Architecture must allow adding WhatsApp OTP later via a Supabase Auth hook without changing app screens beyond the login form.
- Maps: NO Google Maps in v1. Use a fixed areas table (Bhubaneswar localities) + optional lat/lng for distance sorting computed in Postgres (earthdistance/PostGIS if available on free tier, else haversine function).
- Crash & analytics: Firebase Crashlytics + a lightweight events table (section 18). No third-party ad trackers.
- CI: GitHub Actions — analyze, test, build APK on every PR.

## 5. DESIGN SYSTEM — "PREMIUM, CALM, FAST"

Use the frontend-design skill's thinking for visual direction (it is web-oriented; translate its principles into Flutter ThemeData and widgets). The feel: a premium boutique, not a discount app. Think quiet luxury + Indian textile warmth.

Visual direction (propose 2 options in PLAN.md with colour swatches + type pairing before building; I'll pick):

- Warm off-white base (not pure white), deep ink text, ONE rich accent inspired by Odisha textiles (e.g., Sambalpuri maroon, indigo, or turmeric/mustard), one soft secondary.
- Typography: an elegant display face for headings + a highly legible sans for UI. MUST include an Odia-script companion font (e.g., Noto Sans Oriya) with matched sizes/weights so Odia never looks broken. Avoid generic defaults.
- Subtle textile-pattern motifs (ikat-inspired) only as accents: empty states, splash, onboarding — never behind text.
- Generous whitespace, 8-pt spacing grid, 16–20 px radius cards, soft shadows (or none) — no harsh borders.
- Real photos of partners' work are the hero content; UI chrome stays out of the way.

Motion & feel (this is what makes it "hooking"):

- 60 fps on a ₹8,000 Android phone. Profile on a low-end device/emulator profile; no jank.
- Hero transitions from partner card → partner page → work photo viewer.
- Skeleton shimmer loaders (never blank screens or lone spinners).
- Optimistic UI for status updates and favourites; roll back with a gentle toast on failure.
- Haptic ticks on key confirmations (booking placed, status changed, OTP verified).
- Bottom sheets for quick actions; full screens only for multi-step flows.
- Micro-celebration (tasteful, < 1 s) when an order is ready or delivered.
- Pull-to-refresh everywhere lists exist.

Components to build in design_system (with a widget gallery app/screen + golden tests): Buttons (primary/secondary/ghost/destructive, loading state), text fields (with error, helper, prefix ₹, suffix units), OTP input, chips/filter chips, partner card, service row with price, price-list table, status timeline (stepper with dates), order card, measurement form (body diagram + fields), photo grid + full-screen viewer with pinch-zoom, date-promise badge ("Ready by Fri, 12 Dec"), rating stars + review card, empty states (illustrated), error states (with retry), offline banner, bottom navigation, app bar, bottom sheet, dialog, toast/snackbar, skeletons, language switcher, area picker, quantity stepper, kg input, toggle rows, settings list.

Accessibility: min 48 dp tap targets, contrast WCAG AA, supports system font scaling up to 200% without overflow, TalkBack labels on all icons, never colour-only status (always text + icon).

Copy tone: warm, short, plain; English with Odia/Hindi translations reviewed by a native speaker (mark machine translations // TODO(l10n-review)).

## 6. CUSTOMER APP — SCREENS & FLOWS

- Splash → Language pick (English / ଓଡ଼ିଆ / हिन्दी) → 3-card onboarding (skippable): price before you go · ready-date promise · saved measurements.
- Login: mobile number → 6-digit code on WhatsApp (decided 2026-12-04; email is optional and comes later). Customer app also offers **Continue with Google** (2026-12-06); a Google sign-in must then confirm a mobile once with a WhatsApp code, and if that mobile already has an account, Google is linked to it (orders and measurements stay). Shop app: mobile only. Name + area on first login. WhatsApp order updates stay a separate, explicit consent switch.
- Home:
  - Area selector at top (persisted).
  - Search bar ("Blouse stitching", "Pico", "Dry clean saree", "Sambalpuri fabric").
  - Group tiles (Stitching, Alterations, Laundry, Embroidery, Fabrics).
  - "Ready-date champions" (partners with best on-time record), "Near you", "New on GetYourServices".
  - Active orders strip (if any) with live status.
- Search & listing: filters — group, service, area/distance, price range, rating, women tailors only, home measurement available, pickup available, open now, express available, languages spoken. Sort — recommended, nearest, price low→high, rating, on-time %, reply rate. Every shop card shows its reply rate and typical reply time ("Replies to 92% · usually within 20 min"); "recommended" ranks responsive shops higher.
- Partner profile: cover + work gallery (filter by garment), about, specialities, serves (women/men/kids), languages, hours & holidays, address with "Open in Google Maps" (external intent, no SDK), call/WhatsApp buttons (masked rules in §11), full price list grouped by service, each service's turnaround days and earliest ready date, on-time %, reply rate + typical reply time, ratings & reviews with photos, verified badge, "Report this shop".
- Booking — Flow A (custom order):
  - Choose garment(s) + quantity → pick who it's for (self / family profile) → measurements: use saved / take at shop / home measurement visit / "I'll give a sample garment" → upload design references (camera/gallery, up to 10, with notes) → fabric: I have it / buying from a shop on the app (hand-off) / tailor provides → choose visit slot (shop visit or home visit if offered) → ready date is filled in automatically (see §10 capacity rule); the customer can pick a later date, never an earlier one except through express → notes → review & submit request.
  - Partner then sends a quote (price + ready date + any advance they'll collect at shop) → customer accepts / asks to change / declines → order confirmed.
- Booking — Flow B (quick job): pick items from price list with quantity/kg estimate → drop-off at shop or pickup (if offered, with pickup fee shown) → choose slot → submit. Final amount confirmed by partner on receipt (weight/count may differ — see edge cases).
- Booking — Flow C (catalogue): browse items (photos, price per metre/piece, stock status) → pick the slot when they will come to the shop (prebooking is required) → if the shop asks for a token amount, pay it to the shop to confirm → collect at shop / send to my tailor (hand-off flow). The item is held until the end of the chosen slot. No returns on catalogue items: shown clearly before booking.
- Orders tab: active / past. Order detail = status timeline with timestamps, items, measurements used, photos, quote history, promised ready date (and any revised date with reason), amount, paid status, partner contact, help, cancel (rules §11), reschedule, rate & review after completion, reorder.
- Family & measurements: profiles (name, relation, gender, age band), measurement sets per garment type with diagram, unit toggle (inches/cm), history (versioned, never overwritten), "measured by [shop] on [date]" stamp, share a measurement set with a partner for one order only.
- Favourites (shops and specific work photos).
- Notifications inbox (mirrors WhatsApp/push).
- Profile & settings: language, area, notification prefs (per channel), privacy (download my data, delete my account), help & FAQs, contact support (WhatsApp deep link + in-app ticket), terms, privacy policy, app version.
- Help / disputes: raise issue on an order (late, poor fit, damaged, overcharged, lost item, no-show) with photos → ticket with status.

## 7. PARTNER APP — SCREENS & FLOWS

- Onboarding (self-serve + admin verification): mobile + WhatsApp code → shop name, owner name, groups offered, address + area, landmark, hours, holidays, languages, who they serve, home measurement (y/n + radius + fee), pickup/drop (y/n + radius + fee), express (y/n + surcharge %), shop photos (front, inside), work photos (min 5 before going live), ID proof + shop proof upload (private bucket), optional GST/Udyam number, bank/UPI for refunds-to-customers? (NO — v1 holds no money; skip), commission agreement acceptance (versioned, timestamped, IP/device stored). Status: draft → submitted → under_review → live / rejected (reason) / suspended.
- Simple mode toggle: large buttons, fewer fields, Odia-first labels, voice-note option for notes — many tailors are not tech-savvy. Must be usable one-handed in a busy shop.
- Dashboard: today's work — new requests (with SLA timer to respond), due today, overdue, ready for pickup, this month's completed orders & commission due.
- Requests inbox: accept / decline (reason required) / ask a question. Auto-expire if no response in X hours (configurable by admin, default 1 hour, decided 2026-12-03) → customer notified and offered alternatives.
- Quote builder (Flow A): line items from their price list (editable), extras, express surcharge, ready date (date picker that respects their holidays + current load), advance to collect at shop (optional), validity of quote, note. Send → customer.
- Order workspace: update status with one tap; add photos at each stage (received garment, in-progress, ready); record measurements (structured form + photo of their notebook as fallback); revise ready date (reason required → customer notified, counts against on-time %); mark trial done; mark ready; mark delivered + amount collected + payment mode (cash/UPI) → completes order.
- Quick job counter (Flow B): receive items (count/weigh, photo of items with tags — damage-on-receipt photos to protect the shop), set final amount, tag numbers, ready date.
- Catalogue manager (Flow C): add fabric/items with photos, price/unit, stock (in stock / low / out), reserve rules: per shop (optionally per item) either "hold without payment" or "token amount required" (fixed ₹, non-refundable if the customer doesn't come; always refunded if the shop cancels or the item is gone).
- Price list manager: services with price (fixed / from-price / per kg / per metre / quote-only), turnaround days, daily capacity (how many orders of this service the shop can take per day), express availability. Changes apply to new orders only.
- Calendar & capacity: daily capacity per service (set with each service); when a day is full, the earliest ready date moves out a day at a time; the partner can override capacity for a single day (festival rush, leave); holidays & leave (auto-notify customers with active orders).
- Customers: list of customers who ordered via the app, their shared measurement sets (only while sharing consent is active), order history with that shop.
- Staff: invite by mobile number (one-time invite code, 48 h); each person signs in with their own verified number and gets a shop employee ID (`EMP-01`, `EMP-02`…) shown on every action they take. Preset roles Manager / Staff (/ Runner later) plus three owner toggles: edit prices, send quotes, see customer phone numbers. Pause or remove staff (revokes access on the next request). Activity log per employee; the owner can revert a staff status change within 30 min.
- Earnings & commission: monthly statement — completed orders, gross value, commission rate, commission due, invoice PDF, payment status, how to pay (UPI ID/QR of our business shown; partner pays us; admin marks paid). Dispute a line item.
- Reviews: see and reply publicly once per review; report abusive reviews.
- Shop status: open / closed today / on leave (with date range) / paused (stops new requests).
- Handoffs: incoming fabric from fabric shops; outgoing embellishment sub-orders to karigars (who may also be partners).

## 8. ADMIN WEB PANEL

- Partner verification queue (view documents, approve/reject with reason, request more info), partner suspension (with reason, auto-pause listings).
- Orders explorer with filters (status, area, partner, overdue, disputed); full audit trail view.
- Disputes/tickets: assign, internal notes, message customer/partner, resolution outcome (refund-by-partner agreed, re-do, warning, no action), SLA timers.
- Monthly commission run: generate statements for all partners (Edge Function + PDF), mark paid, waive/adjust with reason (audited), overdue reminders.
- Content: areas list, service catalogue taxonomy (garment types, measurement templates), banners, FAQs, WhatsApp template registry, feature flags.
- Reviews moderation queue (flagged reviews).
- Metrics dashboard (section 18).
- Role-based access (super_admin now; support later), every admin action audited with a reason. Admin sign-in needs a second factor (authenticator app, Supabase MFA).
- Partner management: edit any partner field (audited), change the owner's mobile/email or transfer ownership after an ID check (lost-phone recovery), set each partner's commission rate with an effective-from date, verify the "women tailors" badge.

## 9. DATA MODEL (Postgres — design properly, this is a guide not the final schema)

Use UUID PKs, created_at/updated_at (trigger), soft delete (deleted_at) where users can delete, money as integer paise (never float), all timestamps timestamptz stored UTC and displayed IST.

Core tables (refine in PLAN.md):

- profiles (auth user ↔ app profile, display_name, phone, email, language, area_id, roles[], whatsapp_opt_in + timestamp, push tokens table separate)
- areas (name_en, name_or, name_hi, city, lat, lng, active)
- partners (owner_id, shop_name, slug, description, groups[] service_group, address, area_id, lat/lng, landmark, hours jsonb, languages[], serves[], home_measurement {enabled, radius_km, fee_paise}, pickup {enabled, radius_km, fee_paise}, express {enabled, surcharge_pct}, status, verified_at, commission_plan_id, on_time_pct (materialised), rating_avg, rating_count, response_time_p50, reply_rate_pct (materialised, last 30 days))
- partner_staff (partner_id, user_id, role, invited_by, active)
- partner_documents (private storage paths, type, review status)
- partner_holidays (date ranges)
- service_capacity (service_id, per-day capacity) + capacity_overrides (partner_id, date, service_id nullable, capacity) + a per-day booked count derived from orders
- commission_plans (rate_bps, min_fee_paise, flat_monthly_paise, effective_from) + partner_agreements (version, accepted_at, device_info)
- garment_types (group, name i18n, measurement_template_id, flow_type)
- measurement_templates (fields jsonb: key, label i18n, unit, min, max, required, diagram hotspot)
- services (partner_id, garment_type_id, group, flow_type, pricing_mode enum[fixed, from, per_kg, per_metre, per_piece, quote_only], price_paise, turnaround_days, express_allowed, active, version)
- catalogue_items (partner_id, group, name, photos, price_paise, unit, stock_status, attributes jsonb (fabric type, handloom origin, width))
- family_members (customer_id, name, relation, gender, age_band)
- measurement_sets (family_member_id, garment_type_id, values jsonb, unit, measured_by_partner_id nullable, version, supersedes_id)
- measurement_shares (measurement_set_id, partner_id, order_id, granted_at, revoked_at)
- orders (code human-readable e.g. BBS-2412-0042, customer_id, partner_id, family_member_id, flow_type, group, status, mode {shop_visit, home_visit, pickup, dropoff}, slot_start/end, promised_ready_at, revised_ready_at, revision_count, quote_id accepted, amount_estimated_paise, amount_final_paise, amount_paid_paise, payment_mode, paid_at, parent_order_id (for sub-orders), cancellation fields, source)
- order_items (order_id, service_id or catalogue_item_id, garment_type_id, qty, weight_g, unit_price_paise, measurement_set_id, notes, tag_no)
- quotes (order_id, version, line_items jsonb, total_paise, advance_paise, ready_date, valid_until, status {sent, accepted, change_requested, declined, expired, superseded})
- order_events (order_id, from_status, to_status, actor_id, actor_role, note, created_at) — append-only, drives notifications & on-time metrics
- order_media (order_id, stage {reference, received, in_progress, ready, damage, delivery}, storage_path, uploaded_by)
- handoffs (from_order_id, to_order_id, item description, status {pending, in_transit, received, issue})
- reviews (order_id unique, customer_id, partner_id, rating 1–5, text, photos, partner_reply, reply_at, status {published, flagged, hidden})
- tickets + ticket_messages (order_id nullable, raised_by, category, status, assigned_to, resolution)
- commission_ledger (order_id unique, partner_id, base_paise, rate_bps, commission_paise, period yyyymm, status {accrued, invoiced, paid, waived, disputed})
- partner_invoices (partner_id, period, totals, pdf_path, status, due_date, paid_at, paid_reference)
- notifications (user_id, channel, template, payload, status {queued, sent, delivered, failed}, provider_message_id, attempts, error) + notification_prefs
- events (analytics: user_id nullable, name, props jsonb, app, created_at)
- audit_log (actor, action, entity, entity_id, before, after, created_at) — admin & sensitive actions
- feature_flags, app_config (min supported app version, maintenance mode, request expiry hours, reservation hours, etc.)

Indexes on every FK and on (partner_id, status), (customer_id, created_at desc), (area_id, status) for partners, trigram index for search on shop/service names (pg_trgm).

## 10. STATE MACHINES (enforce in the DATABASE via a transition function, not only in the app)

Create a Postgres function transition_order(order_id, to_status, note) that checks allowed transitions + actor role and writes order_events. Direct UPDATEs of status must be blocked by RLS/trigger.

Flow A — custom_order: requested → (accepted | declined | expired) accepted → quoted (partner sends quote) — can loop quoted → change_requested → quoted quoted → confirmed (customer accepts) | quote_declined | quote_expired confirmed → measuring (optional) → in_progress → trial_ready → (alteration_after_trial → in_progress) → ready → delivered → completed Any active state → cancelled_by_customer / cancelled_by_partner (rules §11) delivered → disputed → (resolved → completed)

Flow B — quick_job: requested → accepted → received (final amount set) → in_progress → ready → delivered → completed plus declined, expired, cancelled_*, disputed, no_show (customer never dropped off).

Flow C — catalogue: reserved → (collected → completed) | (handed_off → completed) | reservation_expired | cancelled_*

completed triggers: commission_ledger accrual, review request (after 2 h), on-time metric update. Auto-transitions via pg_cron (or scheduled Edge Function): expire requests, quotes, reservations; mark no_show; overdue alerts; auto-complete delivered after 72 h without dispute.

## 11. BUSINESS RULES

- **Changed 2026-12-08 (user):** customers may pay through the app at the shop when they collect, after the work is done (no advance payment), with a discount (funded by the shop, opt-in) and cashback reward points (funded by Dwaartak); paying at the shop stays. See `docs/DECISIONS.md` "Pay in the app, discount and cashback". Section 5.

- Commission: rate per partner, set only by the master admin after talking to the shop: 8–12 % of amount_final, default 10 % (decided 2026-12-03). Changes apply from an effective date to new orders only; the partner is notified and must re-accept the agreement if the rate goes up. Minimum fee per order and a flat monthly plan are undecided: admin settings, off by default. Accrues only on completed orders that originated on the app. Monthly statement on the 1st; due in 10 days; reminders day 7, 10, 15; auto-pause new requests at 30 days overdue (admin can override).
- Pricing transparency: customer always sees estimate before submitting. If final > estimate by more than 15% (configurable), partner must get customer approval in-app before marking received/confirmed.
- Capacity rule: earliest ready date = first day D, counting from the drop-off/visit day + the service's turnaround days and skipping holidays and closed days, on which that service still has free capacity. Shown before the customer submits; the customer may choose any later date. The shop can still change it in the quote.
- Reply rate: requests answered (accepted, declined or asked a question) before they expired ÷ all requests, last 30 days; typical reply time = median. Shown once the shop has ≥ 5 requests, otherwise "New shop".
- Ready-date promise: partner sets it; each revision requires a reason and notifies the customer; on-time % = delivered/ready on or before the original promised date ÷ completed orders (last 90 days). Shown on profile once ≥ 5 orders.
- Cancellation (customer): free before confirmed (A) / before received (B). After that, the app shows "the shop may charge for work done — discuss with the shop", and the partner records any amount collected. No money moves through us.
- Cancellation (partner): reason required; counts against partner reliability; 3 in 30 days → admin review.
- Catalogue token: v1 still holds no money. The token is paid straight to the shop's UPI ID through a UPI app link; the shop marks it received, which confirms the reservation. Before paying, the customer sees the amount, "non-refundable if you don't come" and the no-returns rule, and must tick to agree. Unconfirmed token reservations release after 30 min.
- Catalogue hold without payment: shown on the shop and on each item as "Holds without payment · subject to demand" (icon + text). Such a hold is a request, not automatic: the customer sees "Waiting for the shop to confirm" and the shop accepts or declines under the same reply timer as service requests (1 hour of opening time). Declined or expired → customer notified with similar items. Counts toward the shop's reply rate.
- Contact privacy: customer phone number is visible to the partner only for active orders and for 7 days after completion; partners can always reach customers through in-app WhatsApp deep link via our template where possible. Partner shop phone is public.
- Reviews: only for completed orders, within 30 days, one per order, editable for 7 days. Partner can reply once. No incentives for reviews.
- Off-platform leakage: do not block it (impossible); instead make on-app valuable (measurements, reminders, on-time badge). Track source on orders; partners can add walk-in orders to use the app as their order book (no commission on source = walk_in).
- Minors & safety: women-only tailor filter (the shop declares "women tailors available"; admin verifies it and the shop gets a "Verified" badge with icon + text; unverified declarations still show, labelled as declared); home measurement visits show the visitor's name & photo in advance; customer can request a female measurer where the shop offers it.

## 12. NOTIFICATIONS

Channels: WhatsApp (utility templates, only if opted in), push (FCM), in-app inbox. Email only for account/legal. Queue every notification in notifications; an Edge Function worker sends, retries with exponential backoff (max 5), and falls back to push if WhatsApp fails. Respect quiet hours (9 pm–8 am IST) for non-urgent messages. De-duplicate (same order + template within 10 min).

Templates (draft text in English + Odia + Hindi; submit to Meta early — approval takes time):

- Customer: request received · partner accepted / declined (with alternatives link) · quote ready (price + date) · order confirmed · measurement visit reminder (day before + 1 h before) · status changed (in progress / trial ready / ready) · ready date revised (new date + reason) · order delivered · review request · reservation expiring · request expired (alternatives).
- Partner: new request (with response timer) · quote accepted / change requested · customer cancelled · reminder: due tomorrow / overdue · new review · monthly statement ready · payment overdue · account approved / rejected / suspended.

Each template has: id, category=utility, variables, language variants, deep link back into the app.

## 13. AUTH & ACCOUNTS

- Email OTP (6 digits, 10-min expiry, 5 attempts then 15-min lockout, resend after 30 s, max 5 resends/hour).
- Session refresh handled silently; if refresh fails, return to login preserving the screen the user was on.
- Account deletion (DPDP-compliant): soft delete immediately (hide profile, revoke sessions), hard delete personal data after 30 days, keep anonymised order rows for partner accounting & tax.
- "Download my data" → JSON export emailed.
- Partner account deletion: blocked while orders are active or commission is unpaid; explain why.
- Device change: measurements and orders come back after login (server is source of truth).

## 14. SECURITY, RLS & PRIVACY

- RLS ON for every table, default deny. Write policies with the Supabase skills and write pgTAP (or SQL) tests for every policy: customer sees only own data; partner owner sees own shop data; staff sees orders but not commission/agreements/documents; admin via is_admin() claim.
- Storage buckets: public-work-photos (public read), order-media (private, signed URLs, access = order participants), partner-docs (private, admin + owner only), review-photos (public after moderation).
- Strip EXIF/GPS from all uploaded photos.
- Rate-limit sensitive Edge Functions (OTP, request creation, review creation, report).
- Validate everything server-side (lengths, ranges, enum values, ownership) — never trust the client.
- Secrets only in Supabase secrets / CI secrets.
- DPDP Act 2023 (India): explicit consent screens for WhatsApp messaging and measurement sharing; purpose-limited data; privacy policy & terms screens (placeholders — I'll provide legal text); consent records stored with timestamp & version.
- Body measurements & photos are sensitive: never shown in notifications, never in logs, never in analytics props.

## 15. LOCALISATION

- English, Odia (ଓଡ଼ିଆ), Hindi via ARB files. Every string externalised from day one — no hard-coded text.
- Numbers: Indian grouping (₹1,23,456), dates "Fri, 12 Dec", 12-hour time with AM/PM.
- Measurement units: inches default, cm toggle; store in mm internally.
- Search must match English, Odia and common transliterations (e.g., "blouse", "blaus", "ବ୍ଲାଉଜ") via a synonyms table.
- Test every screen in all 3 languages at 200% font scale for overflow.

## 16. PERFORMANCE & OFFLINE

- Cold start < 2.5 s on a low-end device; APK < 30 MB (use --split-per-abi).
- Lists paginated (cursor-based), images lazy-loaded with low-res placeholders.
- Offline: cached home, partner profiles viewed, my orders, my measurements readable offline; actions queued (status updates, notes, photos) with clear "will sync" indicator; conflict rule = server wins for status, client retries for notes/photos.
- Realtime subscriptions only on screens that need them (order detail, partner dashboard); unsubscribe on leave.
- Handle Supabase free-tier project pause gracefully (maintenance screen via app_config + retry), and document moving to Pro before launch.

## 17. EDGE CASES — HANDLE AND TEST EVERY ONE (track in docs/EDGE_CASES.md)

### Auth & accounts

1. OTP email lands in spam / delayed → resend timer, "check spam" hint, support link.
2. User enters wrong email, wants to change before verifying.
3. Same person signs up as customer then partner (or vice versa) with same email.
4. Two people share one phone/email (family) → family profiles, not shared accounts.
5. Session expires mid-booking → booking draft saved locally and restored after login.
6. Account deleted while having active orders → block with explanation.
7. Staff removed while logged in → immediate access revocation on next request.
8. App version too old → force-update screen driven by app_config.min_version.

### Discovery & search

9. No partners in selected area → show nearest areas + "notify me when available".
10. Search with typos / Odia / Hinglish → synonyms + trigram fuzzy match.
11. Partner on leave / closed / paused → shown greyed with reopening date, not bookable.
12. Partner at full capacity → bookable but shows later earliest ready date.
13. Price list empty or quote-only → "Price on request" with typical range if available.
14. Partner suspended while customer is viewing → booking fails gracefully.
15. Stale cached data offline → "last updated" label.

### Booking — custom orders

16. Customer has no measurements & shop offers no home visit → must pick shop visit or sample garment.
17. Measurement values out of human range (e.g., 2-inch waist) → validation with friendly message.
18. Customer edits measurements after order confirmed → order keeps its snapshot version; prompt to share new version with partner.
19. Design reference photo too large / unsupported format / upload fails mid-way → compress, retry, resume.
20. Partner doesn't respond before expiry → auto-expire, notify, suggest 3 alternatives.
21. Partner accepts but never sends quote within 24 h → reminder → expiry.
22. Customer requests quote change 5+ times → soft limit warning; partner can close.
23. Quote expires while customer is reading it → accept button disabled, "request fresh quote".
24. Customer and partner act simultaneously (e.g., customer cancels while partner confirms) → DB transition function with row lock; loser sees updated state.
25. Ready date falls on partner holiday → date picker blocks it.
26. Ready date revised multiple times → each revision logged; after 2 revisions customer gets "raise an issue" option.
27. Trial shows poor fit → alteration_after_trial loop; doesn't reset original promised date for on-time metric.
28. Customer no-show for trial/pickup for 14 days → reminders day 3, 7, 14; partner can mark uncollected.
29. Fabric insufficient once tailor measures → partner raises "needs more fabric" with photo; order paused; customer notified.
30. Customer wants to add an item to a confirmed order → new linked order (keep accounting clean).
31. Embellishment sub-order delayed → parent order shows dependency and revised date.

### Booking — quick jobs

32. Actual weight/count differs from estimate → final amount set on receipt; > 15% higher requires customer approval.
33. Item damaged/stained on receipt → partner must photo it at receipt; customer notified with photo.
34. Garment damaged during service (shrink, colour bleed, burn) → dispute flow with before/after photos; resolution recorded (no money via app).
35. Item lost → dispute category "lost item"; escalate to admin within 24 h.
36. Mixed order (some items ready, some delayed) → partial-ready status per item.
37. Pickup requested outside partner's radius → blocked with nearest alternatives.
38. Pickup agent no-show / late → customer can report; slot reschedule.

### Catalogue & hand-off

39. Reserved fabric sold to a walk-in meanwhile → partner marks out of stock; reservation auto-cancelled; customer notified with similar items.
40. Reservation expires → auto-release + notify.
41. Hand-off fabric never reaches tailor → handoff status issue; both partners + customer see it.
42. Tailor rejects handed-off fabric (wrong length/defect) → photo + reason; customer decides.
43. Price changed between reserve and collect → reserved price honoured for reservation window.

### Payments & money (recorded, not processed)

44. Partner forgets to mark payment → reminders; order stays delivered until marked; auto-complete after 72 h uses estimated amount and flags for review.
45. Customer disputes amount charged at shop → dispute with photo of bill.
46. Partner records amount far above quote → requires reason; flagged to admin.
47. Commission statement disputed line item → status disputed, excluded from due until resolved.
48. Partner pays commission partially → track balance.
49. Partner tries to mark app orders as walk_in to avoid commission → detect via order history (order started in app can't change source); audit.

### Reviews & trust

50. Partner's friends post fake reviews → only completed app orders can review; velocity checks.
51. Abusive/defamatory review → report → moderation queue; hidden pending review.
52. Customer tries to review without completed order → not allowed.
53. Partner retaliates in reply → reply moderation via report.

### Notifications

54. WhatsApp template rejected / not yet approved → fallback to push + in-app.
55. User opted out of WhatsApp → never send; still push + in-app.
56. Duplicate notifications from retries → idempotency key per (order, template, status).
57. Notification for a deleted account → drop.
58. Quiet hours → queue non-urgent until 8 am.

### Network, device & platform

59. Offline during status update → queue + sync indicator; conflict resolution.
60. App killed during photo upload → resumable/retry on next launch.
61. Low storage on device → graceful error on camera/upload.
62. Camera/gallery permission denied (incl. "don't ask again") → explain + deep link to settings.
63. Android back button / predictive back in multi-step flows → confirm discard of draft.
64. Deep link to an order the user can't access → friendly "not found" (no data leak).
65. Clock/timezone wrong on device → use server time for all deadlines.
66. Very slow 2G/3G → timeouts with retry, skeletons, image placeholders.
67. Screen rotation / split-screen → no state loss.
68. System dark mode → support dark theme (designed, not auto-inverted).

### Partner operations

69. Partner changes prices with active orders → active orders keep old prices.
70. Partner closes shop permanently with active orders → admin-assisted wind-down; customers notified.
71. Partner's staff marks wrong status → owner can revert one step within 30 min (audited).
72. Partner has two branches → v1: separate partner records linked by owner; v2: branches.
73. Partner not literate in English → Odia simple mode + icons + voice notes.
74. Partner uploads someone else's work photos → report flow; admin removal.

### Admin & compliance

75. Data deletion request while dispute open → retain dispute data as legally needed; explain.
76. Admin mistakenly suspends partner → unsuspend restores listings; audit trail.
77. Supabase free-tier pause/outage → maintenance screen; no data loss in local drafts.

Add any further edge cases you discover to EDGE_CASES.md and tell me.

## 18. ANALYTICS (privacy-safe)

Events: app_open, search (query length only, group, filters), partner_view, booking_started/step/submitted, quote_viewed/accepted/declined, order_completed, review_submitted, cancel (reason), dispute_opened, notification_opened, language_changed. No measurements, phone numbers, or free text in props. Admin dashboard: requests/day, acceptance rate, response time, quote→confirm conversion, on-time %, repeat-customer rate, cancellations by reason, commission accrued vs paid, top searched services with no results (supply gaps by area).

## 19. TESTING

- Unit tests: state machine transitions (allowed + forbidden), pricing/estimate logic, commission calculation (paise rounding), date-promise logic with holidays, measurement validation, formatting (₹, Indian grouping, IST).
- Database tests: every RLS policy (positive + negative), transition function, cron jobs.
- Widget tests: every design-system component + golden tests (light/dark, 3 languages, 1.0× and 2.0× text scale).
- Integration tests: full happy path per flow (A, B, C, hand-off) on emulator against a local Supabase (supabase start) with seed data.
- Edge-case tests mapped 1:1 in EDGE_CASES.md.
- Seed data: 3 areas-worth of realistic Bhubaneswar partners (Patia, Saheed Nagar, Nayapalli), 10 partners, 60 services, sample orders in every status.

## 20. MILESTONES (stop for review after each)

- M0 — Plan: PLAN.md, schema SQL, state diagrams, 2 design directions. → wait for approval.
- M1 — Foundations: monorepo, CI, design_system + gallery, l10n scaffolding, Supabase local setup, migrations for core tables, RLS + tests, auth (email OTP) in both apps.
- M2 — Partner onboarding & profile: partner signup, documents, price list, work photos, admin verification queue.
- M3 — Discovery: customer home, search, filters, partner profile, favourites.
- M4 — Flow B (quick jobs) end-to-end incl. partner counter, statuses, notifications queue (push + in-app).
- M5 — Flow A (custom orders) end-to-end: measurements & family, design refs, quotes, trials, date revisions.
- M6 — Flow C + hand-off.
- M7 — Reviews, disputes/tickets, WhatsApp integration (templates, worker, fallbacks).
- M8 — Commission ledger, monthly statements & invoices (PDF), admin money screens.
- M9 — Polish: motion, empty/error states, dark mode, offline queue, performance pass on low-end device, accessibility pass, all 3 languages reviewed.
- M10 — Release prep: Play Store listing assets, privacy policy/terms screens, app signing, staged rollout plan, Supabase Pro checklist, backup & monitoring.

Definition of done for every milestone: tests green, analyzer clean, no TODO without an issue reference, EDGE_CASES.md updated, PROGRESS.md updated, a short screen recording or screenshots list of what changed.

## 21. OUT OF SCOPE FOR v1 (design for, don't build)

Online payments & payouts (moved into v1 on 2026-12-08: pay through the app at collection, Section 5), iOS release, delivery-agent mode, ready-made/rental group, multi-branch partners, subscriptions for partners, in-app chat (use WhatsApp deep links), AI measurement from photos, other cities, pet-services vertical (but keep partners.vertical so pets can reuse this platform later).

Start now with section 0, step 1: read everything, then give me your questions and the M0 plan. Do not write app code yet.
