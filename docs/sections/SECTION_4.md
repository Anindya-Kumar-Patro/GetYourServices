# Section 4 — Shop onboarding (partner app) + admin approval

Started 2026-12-08 at the user's request. Spec: `docs/SPEC.md` §7 (Onboarding, Price list manager, Calendar & capacity, Shop status), §8 (admin verification), M2. Quick jobs (M4) become Section 5. Stop for review after each step that changes what you see on the phone.

## Decisions (user, 2026-12-08)
- Section 4 = shop onboarding first; quick jobs next section.
- Approval: a small admin web queue in `apps/admin` (runs locally for now; Cloudflare Pages later).
- Simple mode (big buttons, voice notes) waits for the polish milestone; partner screens are built large-tap and Odia-ready now.
- Going live needs **5 work photos** plus a front and an inside shop photo. A draft can be saved without them.
- Shop location: an "I'm at the shop" button takes the phone's exact location once (a public business address). Not at the shop → area centre, and the Home checklist asks for it later.
- Admin sign-in: email + password (set by `tool/grant_admin.sh`) + authenticator app (enrolled on first sign-in).
- Partner agreement: Claude drafts plain-language text from the spec, version `v0-draft`, marked for legal review before launch.
- **Staff management** (user request, 2026-12-08): the owner adds, views, edits, pauses and removes employees; each gets the next EMP ID (never reused).
  - Sign-in: first time with their own mobile + WhatsApp code; then they may set a password and sign in with **shop code + EMP ID + password** (shared shop phone). Forgot password = WhatsApp code again.
  - ID: **masked Aadhaar** only (photo or PDF, private folder) and the **last 4 digits**; never the full number. Owner or the employee can upload; the employee's consent is recorded. Visible to the owner and admin only; never in logs.
  - Remove = access stops at once, history kept ("EMP-03 (removed)"), ID copy deleted 90 days later by the timer job.

- **Admin website** (user, 2026-12-09): step 8 becomes the first version of the one admin website (web only, no admin app). Only the user as super admin for now. Admins can change everything; every change needs a reason and is audited.
- **Web and app** (user, 2026-12-09): every step must work in the phone apps and the web apps.

## What already exists (Section 2)
`create_shop`, `submit_shop` (checks hours + agreement), `accept_agreement`, `partner_documents` + private `partner-docs` bucket, public `work-photos` bucket, `services` with versioned prices, `partner_hours` / `partner_holidays`, `capacity_overrides`, invites/staff RPCs, admin RPCs (status, documents, women-tailors badge; MFA + reason + audit).

## Steps
| # | Step | What |
|---|---|---|
| 1 ✅ | Onboarding data | Migration: `partner_photos` (front / inside / work, path in the shop's own folder, optional garment, order; public only while the shop is live, members always); `my_shops()` (shops I belong to, my role, status); `onboarding_checklist(shop)` (what's missing, one row per item); `submit_shop` also requires a priced service, front + inside photos, 5 work photos, ID proof and shop proof. pgTAP. (Admin reads go through existing RLS; any admin RPCs land with step 8.) |
| 2 ✅ | Partner app shell | No shop → "Register your shop" or "Join with an invite code". One shop → straight in; several → shop picker. Tabs **Home · Shop · Profile** (Orders arrives with quick jobs). Home = setup checklist and status (draft, submitted, under review, rejected with reason, live, suspended). Phone check moved to after step 3 (register a shop yourself with a blank test number). |
| 3 ✅ | Register a shop | One form: shop name, what you offer (categories), area, address, landmark, "I'm at the shop" location, shop phone. One call creates the draft with everything (`create_shop`, retry-safe). **→ phone check** (register with a blank test number …10–12). |
| 4 ✅ | Shop details | About, languages, who you make for, home measurement / pickup / express (radius, fee, surcharge), weekly hours with lunch breaks, holidays and leave. |
| 5 ✅ | Price list | Add services per category from the garment list or your own name; price type (fixed, from, per kg, per metre, quote only), turnaround days, daily capacity, express. Edit = new version, deactivate not delete; one-day capacity override. |
| 6 ✅ | Photos, documents, agreement, submit | Camera or gallery, compressed on the phone, uploaded to the shop's folder; reorder and remove work photos. ID proof and shop proof (photo or PDF, private). Partner agreement (rate shown, version, accepted with device info). Submit → "Under review"; rejected → see the reason, fix, resubmit. **→ phone check.** |
| 7 ✅ | Staff | Migration: short shop code; `employee_ids` (masked Aadhaar path, last 4, consent, uploaded by, delete-after); add/edit/pause/remove RPCs; password sign-in via an Edge Function that turns shop code + EMP ID into the account (rate-limited, same error for every miss, no phone numbers returned). App: Staff list (EMP ID, role, status), add employee (name, mobile, role, 3 permissions → invite code to share), edit, pause, remove with confirm; employee Profile: set/change password, upload masked Aadhaar. pgTAP + Deno + widget tests. **→ phone check.** |
| 8 ✅ | Admin website, first version (expanded 2026-12-09) | One admin website at `/admin/` (Flutter web, same design + data code). Sign in: email + password + authenticator. Dashboard (counts); Shops (approval queue, detail with photos + documents via short-lived links, approve / reject / pause, women-tailors badge, commission); Owners and workers (EMP IDs, roles, pause/remove); Customers (accounts); Complaints (shop reports); GST / Udyam + documents; Audit log. Admin can edit everything, each change with a reason, audited. Only you (super admin) for now. Earnings, payments, refunds, commission owed, cashback and payouts get their admin pages with Section 5. Turn on leaked-password protection. |
| 9 ✅ | End of section | Impeccable audit + polish of the partner screens (phone, dark, 200 %, en/or/hi), docs, goldens. **→ phone check, stop for review.** |

Every new string goes in en/or/hi (or/hi marked TODO(l10n-review)). Uploads never log file names or document contents.
