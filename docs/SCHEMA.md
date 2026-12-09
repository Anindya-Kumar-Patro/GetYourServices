# Database schema (design, Section 2)

Postgres 17 on Supabase (dev `dkehjmdkydsdjxffzsgs`, Mumbai). This is the design to approve; the migrations implement it and win where they differ (differences get noted here).

## Ground rules
- **Schemas:** `public` holds tables the apps reach through the Data API, every one with RLS on and explicit grants. `private` holds helper functions and internal tables; it is never exposed.
- **Keys:** `uuid` (`gen_random_uuid()`) for anything an app or URL sees; `smallint`/`bigint identity` for small reference tables. UUIDv4 index fragmentation does not matter at our size (thousands of rows per day at most); native UUIDv7 arrives with Postgres 18.
- **Columns:** `created_at`, `updated_at` (trigger) everywhere; `deleted_at` only where users delete things. Money: `bigint` paise, `check (>= 0)`. Time: `timestamptz` (UTC); shop hours are `time` in `Asia/Kolkata`. Measurements: `integer` mm. Phone numbers: E.164 text, only in `auth.users` / `profiles`, never in logs or events.
- **Enums** for sets that only grow (statuses, roles, groups); adding a value is one migration.
- **Writes that carry rules go through functions** (RPCs): status changes, invites, quotes, holds. Tables then only allow the plain edits each role may make directly.
- **Policies:** `to authenticated` plus a real ownership check, `(select auth.uid())` wrapped once, helper functions in `private` (security definer, `search_path = ''`, `execute` revoked from everyone but the roles that need it), index on every column a policy or FK uses.
- **Admin:** `private.is_admin()` = a row in `platform_admins` **and** the session is MFA-verified (`auth.jwt()->>'aal' = 'aal2'`). Admin edits to partners/commission go through RPCs that write `audit_log` with a reason.

## Enums
| Enum | Values |
|---|---|
| `service_group` | tailoring, alteration, laundry, dry_clean, embroidery, fabric |
| `flow_type` | custom_order (A), quick_job (B), catalogue (C) |
| `member_role` | owner, manager, staff, runner |
| `member_status` | active, paused, removed |
| `admin_role` | super_admin, support |
| `partner_status` | draft, submitted, under_review, live, rejected, suspended, closed |
| `pricing_mode` | fixed, from, per_kg, per_metre, per_piece, quote_only |
| `hold_policy` | no_payment (shop confirms each hold), token_required |
| `order_status` | A: requested, accepted, declined, expired, quoted, change_requested, confirmed, quote_declined, quote_expired, measuring, in_progress, trial_ready, alteration_after_trial, ready, delivered, completed, disputed, resolved · B adds: received, no_show · C: hold_requested, hold_declined, awaiting_token, reserved, collected, handed_off, reservation_expired · all: cancelled_by_customer, cancelled_by_partner |
| `order_mode` | shop_visit, home_visit, pickup, dropoff |
| `order_source` | app, walk_in |
| `quote_status` | sent, accepted, change_requested, declined, expired, superseded |
| `media_stage` | reference, received, in_progress, ready, damage, delivery |
| `doc_status` | pending, approved, rejected |
| `ledger_status` | accrued, invoiced, paid, waived, disputed |

## Tables

### People and access
| Table | Key columns | Who can do what (RLS) |
|---|---|---|
| `profiles` | id = auth user, display_name, phone (mirror of verified `auth.users.phone`), language, area_id, whatsapp_opt_in_at | self read/update (not phone: set by trigger after OTP); shop members read name + phone of customers only through order rules; admin read |
| `platform_admins` | user_id, role, granted_by, granted_at | self read; **no app writes** — granted by `tool/grant_admin.sh` (email from env) |
| `areas` | id, slug, name_en/or/hi, sort, active | everyone read; admin write |
| `audit_log` | actor, action, entity, entity_id, before, after, reason | admin read; written only by functions |
| `app_config` | + request_reply_minutes (60, opening-time), quote_valid_hours (24), token_confirm_minutes (30), over_estimate_pct (15), auto_complete_hours (72) | everyone read; admin write |

### Shops
| Table | Key columns | RLS |
|---|---|---|
| `partners` | owner_id, shop_name, slug, shop_code (6 chars, never changes), description, groups[], address, area_id, lat/lng, landmark, languages[], serves[], home_measurement/pickup/express settings, status, verified_at, women_tailors_declared, women_tailors_verified_at, hold_policy, token_paise, upi_id, metrics (reply_rate_pct, reply_p50_min, on_time_pct, rating_avg/count) | anyone reads `live` shops (public columns via a `security_invoker` view); members read own shop; owner/manager edit allowed columns (name/address change on a live shop → `under_review`); status/verified/metrics only by admin or functions |
| `partner_hours` | partner_id, weekday, opens, closes (several rows a day allowed) | public read for live shops; owner/manager write; the app saves the whole week with `set_shop_hours(shop, [{weekday, opens, closes}])` (≤ 3 a day, atomic) |
| `partner_holidays` | partner_id, from_date, to_date, note | same; the app adds with `add_shop_holiday(shop, from, to, note)` (from today IST, ≤ 90 days, no overlap) and removes with a delete |
| `partner_members` | partner_id, user_id, role, status, employee_code `EMP-01…`, can_edit_prices, can_send_quotes, can_see_customer_phone, invited_by | members of the shop read; only owner changes (via RPC); one active owner per shop (partial unique index) |
| `partner_invites` | partner_id, phone, role, toggles, code_hash, expires_at (48 h), accepted_by/at | owner read/create/revoke; accepted through `accept_invite(code)` |
| `employee_ids` | partner_id, member_id (one each), storage_path (`<shop>/staff/<member>/…` in partner-docs), last4, consent_at, uploaded_by, delete_after (removal + 90 days) | read: owner, the employee, admin; written only by `save_employee_id` / `remove_employee_id` (owner or the employee, consent required) |
| `private.staff_login_attempts` | account_key (shop code/EMP ID), ip, ok, at | no access; `staff_login_check` / `staff_login_record` for the `staff-sign-in` Edge Function (service role only); trimmed after 7 days |
| `partner_documents` | partner_id, kind, storage_path, status, reviewer note | owner + admin only |
| `commission_rates` | partner_id, rate_bps (800–1200), min_fee_paise (null = off), flat_monthly_paise (null = off), effective_from, set_by, reason | owner read own; admin write via `set_commission()` (audited; a rise needs agreement re-acceptance) |
| `partner_agreements` | partner_id, version, rate_bps, accepted_by, accepted_at, device_info (platform, app, app_version, language, ip only) | owner reads own, admin reads all; written only by `accept_agreement` (owner); `my_agreement(shop)` = current rate, needed?, last acceptance |

Helper: `private.has_shop_permission(partner_id, perm)` — perms: `view_orders`, `respond_requests`, `send_quotes`, `update_orders`, `edit_prices`, `edit_hours`, `edit_profile`, `see_customer_phone`, `view_money`, `manage_staff`, `manage_documents`. Encodes the role table in `DECISIONS.md`; removed/paused members get nothing on the very next request.

### What shops sell
| Table | Key columns | RLS |
|---|---|---|
| `garment_types` | id, group, flow_type, name_en/or/hi, measurement_template_id | everyone read; admin write |
| `measurement_templates` | fields jsonb (key, label ×3, min/max mm, required, diagram hotspot) | same |
| `services` | partner_id, garment_type_id, group, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity, express_allowed, active, version | public read (live shops); write needs `edit_prices` |
| `capacity_overrides` | partner_id, date, service_id (null = all), capacity | members read; `edit_hours` write |
| `catalogue_items` | partner_id, group, name, photos, price_paise, unit, stock_status, attributes, hold_policy override, token_paise override, no_returns (always true v1) | public read; `edit_prices` write |

`earliest_ready_date(service_id, drop_off date, qty)`: drop-off + turnaround days, skipping holidays/closed days, then the first day where booked + qty ≤ capacity (override wins). Customers may only choose that date or later (express excepted).

### Customers
| Table | Key columns | RLS |
|---|---|---|
| `family_members` | customer_id, name, relation, gender, age_band | owner only |
| `measurement_sets` | family_member_id, garment_type_id, values jsonb (mm), measured_by_partner_id, version, supersedes_id | customer full; a shop reads only while a `measurement_share` is active; a shop can add a new version for a shared set |
| `measurement_shares` | set_id, partner_id, order_id, granted_at, revoked_at | customer grants/revokes; shop reads own |

### Orders
| Table | Key columns | RLS |
|---|---|---|
| `orders` | code `BBS-YYMM-NNNN`, customer_id, partner_id, family_member_id, flow_type, group, status, mode, slot_start/end, respond_by, promised_ready_at, revised_ready_at, revision_count, accepted_quote_id, amounts (estimated/final/paid paise), payment_mode, token_paise, token_received_at, parent_order_id, source, cancel fields, assigned_member_id | customer: own; shop: `view_orders` (runner: assigned only — **not built yet**: runners currently see no orders until the runner role gets its screens). **No direct status writes** — trigger rejects them unless inside `transition_order()` |
| `order_items` | order_id, service_id \| catalogue_item_id, garment_type_id, qty, weight_g, unit_price_paise, measurement_set_id, notes, tag_no | follows the order |
| `quotes` | order_id, version, line_items, total_paise, advance_paise, ready_date, valid_until (24 h), status | customer reads own; shop creates with `send_quotes` via `send_quote()` |
| `order_events` | order_id, from/to status, actor_id, actor_role, employee_code, note | read like the order; insert only by functions; append-only |
| `order_media` | order_id, stage, storage_path, uploaded_by | order participants |
| `handoffs` | from_order_id, to_order_id, item, status | both shops + customer |
| `order_code_counters` (private) | yymm, last_no | functions only |

`transition_order(order_id, to_status, note)` checks the allowed-transition table for the flow, the caller's side (customer / shop permission / system) and side conditions (final > estimate by 15 % needs customer approval; reason required for decline/cancel/date revision), sets deadlines (`respond_by` via the opening-hours clock), writes `order_events`, and on `completed` accrues commission. Staff status changes can be reverted by the owner within 30 min.

Opening-hours clock `private.add_open_minutes(partner_id, from, minutes)`: walks `partner_hours`/holidays in IST. A request at 21:00 to a shop opening 10:00 is due 11:00 next open day.

### After the order
| Table | Key columns | RLS |
|---|---|---|
| `reviews` | order_id unique, customer_id, partner_id, rating, text, photos, partner_reply, status | public read `published`; customer writes own once after completion; owner/manager replies once |
| `shop_reports` | partner_id, reporter_id, reason (closed_or_moved, wrong_details, rude_or_unsafe, fake_or_stolen, other + note), status open/actioned/dismissed | customer inserts own about a live shop (one open per shop); reporter + admin read; admin resolves; the shop never sees them |
| `favourite_shops` | customer_id, partner_id (pk pair), created_at; `saved_shops(area)` lists live ones | customer reads, adds (live shops) and removes own; no update; shops, admins and anon see nothing |
| `partner_photos` | partner_id, kind front/inside/work (one front, one inside, ≤ 40 work), storage_path in the shop's folder, garment_type_id (work only), caption, sort; `my_shops()`, `onboarding_checklist(shop)` | public while the shop is live; members read always; owner/manager add, arrange, remove; file path never changes |
| `tickets`, `ticket_messages` | order_id?, raised_by, category, status, assigned_to, resolution | raiser + involved shop + admin |
| `commission_ledger` | order_id unique, partner_id, base_paise, rate_bps, commission_paise, period, status | owner (`view_money`) + admin; written by functions |
| `partner_invoices` | partner_id, period, totals, pdf_path, status, due_date, paid_at, reference | owner + admin |
| `notifications` | user_id, channel, template, payload (no PII), status, attempts, provider_id | user reads own; written by functions |
| `notification_prefs` | user_id, channel toggles | self |
| `analytics_events` | user_id?, name, props (allow-listed keys, no PII), app | insert own; admin read |

## Scheduled jobs (`pg_cron`, every 5 min unless noted)
- expire requests past `respond_by` → `expired` (+ notify, suggest alternatives)
- expire quotes past `valid_until` → `quote_expired`
- release holds: unconfirmed token after 30 min, no-payment hold not answered in time, reserved past slot end → `reservation_expired`
- auto-complete `delivered` after 72 h without dispute
- nightly: reply rate / reply p50 (30 days), on-time % (90 days, ≥ 5 orders), rating averages

## Storage
| Bucket | Public | Who |
|---|---|---|
| `work-photos` | read public | shop `edit_profile` writes `partner_id/…` |
| `order-media` | no | order participants, signed URLs |
| `partner-docs` | no | owner + admin |
| `review-photos` | after moderation | reviewer writes own |

## Sign-in
- Customer app also: Google (`signInWithIdToken`), then the mobile is confirmed with `updateUser(phone)` / `verifyOTP(type: phone_change)`. Mobile already taken (`phone_exists`) → `delete_unverified_account()` removes the new empty account (refused if it has a verified mobile or any orders, shop membership, family or consents), the person signs in to the older account by code, and `linkIdentityWithIdToken` adds Google to it (manual linking on).
- Mobile number + 6-digit WhatsApp code (`signInWithOtp(phone)` / `verifyOTP(type: sms)`); the verified number is `auth.users.phone` and a trigger mirrors it into `profiles` (E.164). First login: name, area, consents (terms, privacy, WhatsApp updates).
- Send SMS hook → Edge Function `whatsapp-otp` (signed with the hook secret; Meta Cloud API authentication template; never logs the number or code). Dev: Supabase test numbers with a fixed code kept in `supabase/.env`, nothing sent. Until Meta credentials exist, real numbers get "not available yet".
- Partner app: no active membership → "Join your shop" (invite code); customer app goes straight to home.
- Authorization never reads `user_metadata`.
