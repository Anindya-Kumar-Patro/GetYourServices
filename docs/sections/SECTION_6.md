# Section 6: Salon and beauty appointments (plan answered 2026-12-24)

Focus: hair salons and beauty parlours. Tailoring is hidden (code kept).

Asked for on 2026-12-23: "restructure the app like Luzo, for haircare, salon …".

This section replaces the old plan (Flow A, custom tailoring orders), which moves to Section 7.

Nothing gets built until the open questions at the end are answered and this brief is approved.

## Decided (user, 2026-12-23)
- **Salon and beauty join Dwaartak.** It becomes a marketplace for more than one kind of service.
- **Launch categories:**
  - Salon & haircare
  - Beauty: skin, spa, nails, makeup
- **Salons are booked by time slot at the shop.** The customer picks services and a slot, then visits the salon.
- **No home visits** in this section.
- **Plan first** (this brief), then build step by step with a phone check after each visible step.

## Decided (user, 2026-12-24)
- **Focus: hair salons and beauty parlours only.** The tailoring and laundry code stays in the repo for later use, but it is hidden in the app: no tailoring categories, shop types or flows are shown.
- **Booking flow, Luzo-style:**
  1. The customer opens a salon.
  2. They choose one or more services (e.g. body massage, female haircut, male haircut, hair spa). Each service shows a description, a price and a duration.
  3. Next is a timings page with free slots.
  4. Then an offers page: apply an offer. Below it are the final bill and **Book**.
- **The shop picks its slot interval:** every 15, 30 or 60 minutes (or another step it chooses), set in shop mode.

## What changes in the customer app (Luzo-style structure, Dwaartak's own look)
The structure follows Luzo: category-first Home, nearby salons, offers, and book again. The colours, type and components stay Dwaartak's (A · Maroon-forward, design tokens). We don't copy Luzo's visuals or wording.

**Home, top to bottom:**
1. Area and search: "Haircut, facial, hair spa …".
2. **Category row:** big tiles with an icon and a label, two lines at 200 % text.
   - Hair, Skin, Spa, Nails, Makeup, Men's grooming.
3. **Your next appointment:** a card with a countdown, Directions and Reschedule. Shown only when the customer has one.
4. **Offers near you:** salons with an app-booking discount (the existing 0–30 % shop discount) and, if wanted, off-peak deals.
5. **Popular near you:** salon cards with photo, rating, distance, "from ₹X" and the next free slot ("Today 4:30 PM").
6. **Book again:** the last salon and services, rebooked in one tap.

**Category page:** service chips (Haircut, Hair colour, Keratin …), filters (men / women / unisex, distance, price, rating, open now) and a list of salons with their next free slots.

**Salon page:** photos, rating, hours, the service menu grouped by category (each service with its price and duration), "Book in the app, save X %" and chat.

**Booking:**
1. Pick services; the total time adds up (e.g. 45 min + 30 min).
2. Pick a day: a 7-day strip.
3. Pick a time: slot chips, morning / afternoon / evening.
4. Review: bill with the discount, salon address, cancellation rule.
5. Book.
6. The booking is **confirmed**.
7. Reminder push 2 h before.

**Appointments tab:** this replaces "Orders". It shows upcoming and past appointments, with Reschedule, Cancel, Directions, Chat and "What to pay".

## What changes in shop mode (salons)
- **Register your shop** asks what kind of shop it is (hair salon / beauty parlour; tailor and laundry hidden for now). It then shows the right service menu template and the right Home.
- **Service menu:** each service has a price ("from ₹X" allowed), a duration (15-minute steps), and men / women / unisex.
- **Capacity:** the number of chairs or seats per time slot. Hours and holidays come from what already exists.
- **Today:** a day timeline of bookings.
  - Each booking can be marked Arrived → Done (with the amount, paid by cash or UPI) or No-show.
  - "Block time" covers walk-ins and breaks.
- The ₹99 monthly fee, staff, EMP IDs, the agreement and chat work the same as for tailors.

## What changes in admin
- Shops have a type filter, and the verification queue shows the shop type.
- Appointments sit in the Orders page, filtered by type.
- The dashboard counts bookings today and this month.

## Data (all migrations, with RLS and pgTAP)
- **`partners.vertical`** (clothing / beauty) and **`partners.shop_kind`** (hair_salon / beauty_parlour), added in step 2. Only categories already had a vertical.
- **New `flow_type` value `appointment`.** Service categories gain hair / skin / spa / nails / makeup / grooming, each with an Odia and Hindi name.
- **`services` table:** `duration_min` and `audience` (men / women / unisex) for appointment services.
- **`partners`:** `seats` (capacity) and `slot_step_min`, which the shop chooses (15 / 30 / 60 …).
- **`services`:** gains a `description` (en, plus optional or/hi).
- **New RPCs:**
  - `free_slots(shop, day, total_minutes)`: works from hours, holidays, seats, existing bookings and blocks.
  - `book_appointment`: rechecks the slot inside a lock, so two people can't take the last seat.
  - `reschedule_appointment`, `cancel_appointment`, `mark_arrived`, `complete_appointment`, `mark_no_show`, `block_time`.
- **Appointments reuse `orders`** (`slot_start` / `slot_end` already exist), with a new status path:
  - requested? → confirmed → arrived → completed
  - side exits: cancelled_by_customer, cancelled_by_shop, no_show
- **Timers:** reminder 2 h before; auto no-show 30 min after the slot (or by the shop); auto-complete if the shop forgets.

## Steps (proposed)

| # | Step | What it delivers |
|---|---|---|
| 1 ✅ | Data | Vertical, categories, durations, seats, the appointment status path, slot engine, booking RPCs with locking, timers. RLS + pgTAP, including two people racing for the last slot. |
| 2 ✅ | Shop: salon setup | Shop type at registration, salon menu template, durations, men/women/unisex, seats, admin verification shows the type. |
| 3 | Customer: new Home + category pages | Category row, next appointment, offers, popular near you, book again; category page with filters. Search finds services. |
| 4 | Customer: book an appointment | Salon page menu (services with description, price, duration) → timings → offers + final bill → Book (confirmed at once). Reschedule and cancel by the rules. Appointments in the tab, with reminders. |
| 5 | Shop: Today timeline + offers | Day view, Arrived / Done (amount, cash or UPI) / No-show, block time, cancel with reason, notifications; the salon's offers editor. |
| 6 | Admin | Coupon codes, salon verification, appointments in Orders, dashboard counts. |
| 7 | End of section | Impeccable audit and polish (dark mode, 200 % text, en/or/hi), docs, goldens. **→ phone check, stop for review.** |

## Answers (user, 2026-12-24)
1. **Tailoring:** hidden in the app; the code stays for later.
2. **Booking is instant:** a free slot is confirmed at once. The salon can still cancel with a reason, and the customer is notified. There is no Requests step for salons.
3. **Capacity:** the number of seats. Each slot takes as many bookings as the salon has seats, and the salon sets its own slot interval (15 / 30 / 60 min …).
4. **Rules (defaults accepted):**
   - Free cancel or reschedule until 2 h before.
   - A booking becomes a no-show 15 min after the slot starts, and there's no penalty in v1.
   - The customer pays at the salon (cash, or UPI to the salon).
   - Prices are fixed or "from ₹X".
   - Every salon and service is tagged men / women / unisex, and the list can be filtered by it.
   - Salons pay the same ₹99 a month fee.
   - Ratings stay hidden until real reviews exist.
5. **Offers page (before the bill):** both kinds below can be applied. Only one offer at a time unless decided otherwise.
   - **Salon's own offers.** The salon creates them: % off, ₹ off above a minimum bill, or off-peak (days and hours).
   - **Dwaartak coupon codes.** Admin creates them, e.g. FIRST50.

6. **Dwaartak coupons:** a salon chooses which Dwaartak coupons it accepts, and it carries the discount. Dwaartak pays nothing back.
7. **No stacking:** one offer or one coupon per booking. The app pre-selects the best one, and the customer can change it.
8. **Name:** stays "Dwaartak". The new tagline is "Making life easier" (or/hi drafts marked for review).
