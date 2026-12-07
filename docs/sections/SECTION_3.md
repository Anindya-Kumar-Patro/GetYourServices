# Section 3 — Discovery (customer app)

Started 2026-12-06 at the user's request ("start Section 3 with home"). Spec: `docs/SPEC.md` §6 (Home, Search & listing, Partner profile, Favourites). Stop for review after each step that changes what you see on the phone.

## Decisions (user, 2026-12-06)
- Bottom bar: **Home · Orders · Profile**. The Search tab goes; search lives in a bar at the top of Home.
- Top of Home: **location line** (area, city ▾), like Luzo. First open asks for location permission and snaps to the nearest of the 42 areas; tap to pick an area or re-detect. Only the area is saved (profile), never coordinates. Coarse location only.
- Sample data: ~40 live shops over 15+ areas (dev seed only).
- **Shoe laundry** is a new service category (user, 2026-12-06). Home layout (user's reference): search box, then one row of four tiles: **Tailoring · Laundry · Shoe laundry · More** (More = every category). The three tiles are the first three categories by admin sort order.

## Steps
| # | Step | What |
|---|---|---|
| 1 ✅ | Discovery data | Migration: approximate centre point per area (`areas.lat/lng`), `discover_shops(area, category, query, limit)` (live shops only, distance from the area centre, from-price, open now, reply/on-time/rating, women-tailors badge). pgTAP. Seed: 30 more shops with coordinates, services, hours, metrics. |
| 2 ✅ | Home | 3 tabs; location line + area sheet + "use my location" (geolocator, coarse); search bar; category tiles (filter); "Shops near you" list; empty/error/offline states; goldens en/or/hi, light/dark, 200 %. **→ phone check, stop for review.** |
| 3 ✅ | Search & results | Search screen from the bar: shop names, services, garments in any language; Sort chip (recommended, nearest, highest rated, most on time, quickest to reply) and Filters chip (open now, women tailors verified, home measurement, pickup & drop, express, rating 3.5+/4.0+/4.5+) plus category chips. No price on cards and no price sort (user, 2026-12-07). **→ phone check.** |
| 4 ✅ | Shop profile | Header, badges, reply rate + typical reply time, on-time %, hours & holidays, address → Google Maps intent, call/WhatsApp, price list grouped by category with turnaround and earliest ready date, reviews, report. |
| 5 ✅ | Favourites | Save shops (heart on shop page and cards, optimistic); Saved shops in Profile, newest first, Undo on remove. Private to the customer; not-live shops hidden, save kept. Work-photo saves come with the gallery. Migration + RLS + tests. **→ phone check, end of Section 3.** |

"Recommended" order: open and accepting first, then distance band (≤ 2 km, ≤ 5 km, further), then reply rate and rating. Written down here so the ranking is explicit and testable.

Area centre points are approximate (drafted, TODO verify on a map); they only affect nearest-area detection and distances.
