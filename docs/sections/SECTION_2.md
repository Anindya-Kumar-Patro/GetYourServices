# SECTION 2 — Database, security and sign-in

Written by Claude from `docs/SPEC.md` and the decisions of 2026-12-03/04 (no separate brief was supplied; if you have one from your set of seven, paste it and it wins).

Goal: the whole backend the later feature sections build on, correct and locked down from day one, plus sign-in in both apps. No feature screens beyond sign-in and profile setup.

Full schema design: `docs/SCHEMA.md`. Every step ends with: migrations pushed to **dev only**, pgTAP green (`tool/db_test.sh`), advisors clean, Flutter tests green, analyzer zero.

## Steps

| # | Step | Output |
|---|---|---|
| 0 | Plan + schema design | this file, `docs/SCHEMA.md` → **stop for approval** |
| 1 | Rename to Dwaartak | app labels, `applicationId` `in.dwaartak.app` / `in.dwaartak.pro` (+ `.dev`, `.staging`), ARB titles, docs. Repo/folder name unchanged unless you ask |
| 2 | Foundation migration | extensions (`pg_trgm`, `pg_cron`), `private` schema, enums, `touch_updated_at`, `audit_log`, `areas` (seeded from the reviewed list), `profiles` + new-user trigger, `platform_admins` + `is_admin()` (needs MFA), extended `app_config` (timers, thresholds) |
| 3 | Shops and people | `partners`, `partner_hours`, `partner_holidays`, `partner_members` (owner/manager/staff/runner + 3 toggles + `EMP-nn`), `partner_invites`, `partner_documents`, `commission_rates`, `partner_agreements`, `has_shop_permission()`, staff/ownership RPCs |
| 4 | What shops sell | `service_groups`, `garment_types`, `measurement_templates`, `services` (price, turnaround, daily capacity), `capacity_overrides`, `catalogue_items`, `earliest_ready_date()` |
| 5 | Customers | `family_members`, `measurement_sets` (versioned), `measurement_shares` |
| 6 | Orders | `orders`, `order_items`, `quotes`, `order_events`, `order_media`, `handoffs`, order codes `BBS-YYMM-NNNN`, `transition_order()` (the only way status changes), opening-hours deadline clock, catalogue holds and tokens |
| 7 | After the order | `reviews`, `tickets` + `ticket_messages`, `commission_ledger`, `partner_invoices`, `notifications` queue + prefs, `analytics_events` |
| 8 | Timers and metrics | `pg_cron` jobs: expire requests / quotes / holds, auto-complete after 72 h, reply rate + on-time % + ratings refresh |
| 9 | Storage | buckets `work-photos` (public), `order-media`, `partner-docs`, `review-photos` with policies |
| 10 | Sign-in | email OTP (both apps), name + area + WhatsApp-verified mobile on first login, partner vs customer role routing, sign-out, session expiry. WhatsApp sender: Send SMS hook Edge Function, dev uses Supabase test numbers |
| 11 | Dev seed data | 10 partners in Patia / Saheed Nagar / Nayapalli, ~60 services, orders in every status (dev project only, never in migrations) |
| 12 | Review + close | `/review` of all SQL against the Supabase skills, EDGE_CASES.md, PROGRESS.md → **stop for review** |

## Testing
- pgTAP file per migration group in `supabase/tests/database/`: every policy positive + negative for every role (anon, customer, other customer, owner, manager, staff with/without toggles, removed staff, other shop, admin without MFA, admin with MFA), every RPC, every allowed and forbidden status transition, timers with fixed clocks.
- Dart: repository + sign-in flow widget tests with a fake backend; no test hits the cloud from CI.
- CI does not touch the dev database (it would need a database password in GitHub); DB tests run here before every push.

## Out of this section
Feature screens (onboarding, search, booking, order workspace, admin panel UI), WhatsApp order-update templates, PDFs, payments. Admin actions exist as SQL functions now and get screens later.
