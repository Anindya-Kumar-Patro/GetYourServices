# Section 5 — Quick jobs end to end + chat (plan approved 2026-12-09)

Started 2026-12-09 at the user's request. Spec: `docs/SPEC.md` §6 (Booking — Flow B, Orders tab), §7 (Requests inbox, Quick job counter, Order workspace), §10 (Flow B state machine), §11 (pricing transparency, capacity, cancellation, contact privacy), §12 (notifications), milestone M4. Flow A (custom orders, measurements, quotes) and Flow C (fabric) are later sections.

Every step works in the phone apps and the web apps (`/app/`, `/pro/`, `/admin/`). Stop for review after each step that changes what you see on the phone.

## Decided (user, 2026-12-09)
- Booking + chatting app for now. **No payments through Dwaartak yet**: customers pay the shop directly (cash / UPI). In-app payment, the gateway split and cashback come at a later stage (research kept in `docs/DECISIONS.md`).
- Orders booked through the app get the shop's **app-booking discount**, shown in the app with the full amount including GST and fees.
- A **"What to pay"** button on the order works out the amount to pay the shop.
- **Chat** between customer and shop.

## Already in the database (Section 2)
`orders`, `order_items`, `order_events`, `order_media`, `transition_order()` with the Flow B transition table, `create_order_request`, `record_receipt` (final amount, > 15 % over the estimate needs `approve_final_amount`), `deliver_order` (amount collected + cash/UPI), `revise_ready_date`, `revert_last_status`, `earliest_ready_date` (capacity + holidays), `run_timers` (expire requests after 1 opening hour, no-show, auto-complete after 72 h), `commission_ledger` accrual on completion (monthly statement), `notifications` table. Checked and extended, not rebuilt.

## Steps

| # | Step | What it delivers |
|---|---|---|
| 1 ✅ | Booking data + discount + chat data | Migrations: shop app-booking discount (0–30 %), bill breakdown on orders (items, discount, pickup fee, total), chat threads + messages (+ photos), read markers, push tokens. RLS + pgTAP for every rule. |
| 2 ✅ | Customer: book a quick job | Shop page shows "Book in the app, save X %". Book: pick services (qty, or kg estimate for per-kg), drop-off or pickup (free or the shop's fee) with the time, slot, earliest ready date (later dates allowed), estimate with the discount and the total (prices include GST), notes → request sent → "Waiting for the shop" with the reply timer. |
| 3 ✅ | Shop: requests + notifications | Home → New requests with the reply timer; accept / decline (reason); expired requests go back to the customer with similar shops. In-app notifications list in both apps and push notifications on phones and in the browser (Firebase Cloud Messaging, sent by an Edge Function from the `notifications` queue). |
| 4 ✅ | Chat | Customer ↔ shop messages: "Ask the shop" before booking and one chat per order, unread badges, notifications, report / block. Shop staff answer with their EMP ID shown. Phone numbers stay hidden by the usual rules. |
| 5 ✅ | Shop: counter | Receive items: count / weigh, photos (incl. damage on receipt), tag numbers, final amount (> 15 % over the estimate → the customer approves in the app first), ready date; In progress → Ready (one tap each); revise the ready date with a reason; owner can undo a staff change within 30 min. |
| 6 ✅ | Customer: Orders | Orders tab (active / past), order detail: timeline with times, items, photos, ready date (and revisions with reasons), chat, approve a higher final amount, cancel (free before the shop receives the items), help. Active orders on Home. |
| 7 ✅ | Collect: "What to pay" | Customer and shop see the same bill: items, app discount, pickup fee, total to pay. Pay the shop directly: cash, or "Pay the shop by UPI" (opens the UPI app with the shop's UPI ID and amount; the money never passes through Dwaartak); the shop marks delivered with the amount and cash/UPI → completed; commission recorded for the monthly statement (on the amount after discount). |
| 8 ✅ | Admin | Orders (search, status, timeline), chats only when reported, discount per shop, commission per shop and month (the statement itself is a later section), dashboard adds orders today / this month. |
| 9 ✅ | End of section | Impeccable audit + polish (dark, 200 %, en/or/hi), docs, goldens. **→ phone check, stop for review.** |

## Answers (user, 2026-12-09)
1. **Chat:** yes as proposed — "Ask the shop" before booking (counts toward reply rate) and one chat per order until 7 days after collection; text + photos; staff with request permission answer with their EMP ID; kept 1 year; report a message; admin reads a chat only when reported.
2. **Discount:** each shop picks its own app-booking discount (0–30 %, 0 allowed).
3. **Bill:** the shop's prices already include GST, so the bill shows price, app discount and the total to pay (no GST line). **"Pay the shop by UPI"** opens the customer's UPI app with the shop's UPI ID and the amount filled in; the money goes straight to the shop (no gateway, no fee for Dwaartak); the shop marks it paid (cash / UPI).
4. **Pickup / delivery:** the shop decides (free or a fee, from Shop details). The shop page says "Pickup available · free" or "· ₹X"; the customer chooses drop-off or pickup and the timing. Shop banner: the discount ("Book in the app, save X %"); if the shop gives no discount but offers free pickup / delivery, that becomes the banner instead.
5. **Walk-in orders:** not needed (step 8 dropped).
6. **Push notifications:** required (Firebase, set up by the user; steps in PROGRESS "Waiting on you").
7. **Commission:** recorded on each completed app order (after discount); statements and invoices in a later section.
