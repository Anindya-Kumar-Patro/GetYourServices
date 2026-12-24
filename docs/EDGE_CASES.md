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
| S1-7 | Low-end device: gallery at 60 fps (profile run) | partial — profile run on the user's mid-range phone (OnePlus CPH2649, Android 17): scrolling all 9 pages, 9,931 frames, p99 build 2.2 ms / raster 4.5 ms, 1 frame over 16.7 ms. Low-end emulator run still owed (needs ~12 GB disk) | `apps/gallery/integration_test/perf_test.dart`; results `docs/perf/2026-12-03_oneplus-cph2649_profile.json` |
| S1-8 | 360×640, 412×915, foldable, split-screen, landscape | handled — start-up flow (picker → home → tab switch) at 360×640, 412×915, 915×412, 412×440 split-screen and 840×900 unfolded, each at 100 % and 200 % text; rail from 600 dp; lists capped at 600 dp and centred; landscape checked on the phone | `packages/shell/test/startup_flow_test.dart` `screen_sizes_no_overflow *` (10 tests) |
| S1-9 | Fonts load offline, no fallback flash | handled by design — fonts bundled; native splash hands over to the Flutter splash at the same mark size/position. Phone run: picker renders Odia, Hindi and English correctly on first launch | frame-by-frame handover not captured |
| S1-10 | OTP: paste 6 digits, paste with spaces, non-digits ignored, backspace moves back | handled | `packages/design_system/test/components/behaviour_test.dart` `otp_*` (5 tests) |
| S1-11 | TalkBack labels; status reads "Status: Ready" | handled — Android labeled-tap-target guideline passes on every gallery page | `packages/design_system/test/components/behaviour_test.dart` `status_pill_reads_as_status`, `apps/gallery/test/gallery_matrix_test.dart` `a11y guidelines *` |
| S1-12 | Tap targets ≥ 48 dp even when visually smaller | handled — Android tap-target guideline on every page at 100% and 200% | `apps/gallery/test/gallery_matrix_test.dart` `a11y guidelines *` |
| S1-13 | Theme switch animates without jank (ThemeExtension lerp) | handled on the test phone — 4 switches, 296 frames, p99 build 13.3 ms, 1 frame over budget; watch on low-end (≈3× slower CPU would push p99 past budget) | `perf_test.dart` `theme_switch` |
| S1-14 | Locale switch updates text without restart | handled — `GysLocales.delegates` on MaterialApp; switching `locale` rebuilds our strings and Material's | `packages/l10n/test/format_test.dart` `locale_switch_updates_text_without_restart` |
| S1-15 | No layout assumes LTR | handled — every gallery page lays out under `TextDirection.rtl` at 200 % text without overflow | `apps/gallery/test/gallery_matrix_test.dart` `rtl_directionality_lays_out *` (7 tests) |

## Section 2 (spec §15, database and sign-in)

| # | Edge case | Status | Test |
|---|---|---|---|
| S2-1 | Code delayed / not received → resend after 60 s, clear message when WhatsApp is down or rate-limited | handled | `packages/shell/test/session_test.dart` `resend_waits_60_seconds`, `whatsapp_sender_down_is_explained`, `too_many_tries_is_explained` |
| S2-7 | Staff removed while logged in → access revoked on the next request | handled (database) | `supabase/tests/database/shops.test.sql` "a paused member loses access at once"; app sign-out on revocation: later section |
| S2-12 | Partner at full capacity → bookable with a later earliest date | handled | `orders.test.sql` "two blouses fill day 3…", "a closed day is skipped" |
| S2-20 | Partner doesn't respond → auto-expire | handled (expiry); alternatives suggestion: later section | `timers_metrics.test.sql` "one of each timer fires" |
| S2-23 | Quote expires while the customer reads it → cannot accept | handled | `orders.test.sql` "an old quote cannot be accepted"; expiry: `timers_metrics.test.sql` |
| S2-32 | Weight/count differs from estimate; > 15 % needs customer approval | handled | `orders.test.sql` "up to 15 % over…", "more than 15 % over needs a reason", "the customer approves" |
| S2-40 | Reservation expires → auto-release | handled | `timers_metrics.test.sql` |
| S2-43 | Price changed between reserve and collect → reserved price honoured | handled by design — order items freeze unit price and service version | `catalogue.test.sql` "a price change bumps the version"; `order_items.unit_price_paise` |
| S2-49 | Walk-in source cannot be used to dodge commission on app orders | partial — `orders.source` set at creation and not writable by apps; walk-in creation itself comes with the order book section | `orders.test.sql` "customers cannot change an order directly" |
| S2-71 | Staff marks the wrong status → owner reverts within 30 min (audited) | handled | `orders.test.sql` "the owner undoes a staff change", "only the latest staff change, once" |
| S2-76 | Admin mistakenly suspends a partner → unsuspend, audit trail | handled | `shops.test.sql` (status moves suspended ↔ live, audit row) |
| S2-D1 | Account deletion while orders are open / shop owned | handled — blocked with the reason; 24 h grace, cancellable | `reviews_analytics_deletion.test.sql`, `session_test.dart` `delete_account_*` |
| S2-D2 | Invite code forwarded to someone else | handled — code works only with the invited, verified mobile | `shops.test.sql` "a code is useless on another person's number" |
| S2-D3 | Admin session without MFA | handled — admin rights need aal2; `is_super_admin()` is never null | `foundation.test.sql`, `shops.test.sql` "admin actions need MFA" |
| S2-G1 | Google sign-in without a mobile | handled — gate shows "Confirm your mobile" before setup; orders already refuse accounts without a verified mobile | `session_test.dart` `google_then_confirm_mobile_then_setup_with_name_prefilled` |
| S2-G2 | Google account's mobile already has an account | handled — verify that number, Google is linked to the older account; the empty new one is removed | `session_test.dart` `google_mobile_in_use_links_google_to_that_account`, `google_link.test.sql` |
| S2-G3 | Someone tries to remove an account that is in use | handled — refused if it has a verified mobile, orders, shop, family or consents | `google_link.test.sql` |
| S2-G4 | Person closes the Google sheet | handled — stays on sign-in, no error | `google_closed_sheet_stays_on_sign_in` |
| S2-G5 | Google links fails after the code (e.g. token expired) | handled — still signed in; toast says use the mobile next time | `FakeAuthRepository.linkFails` path; live check pending Google keys |
| S3-1 | Customer refuses location / "don't ask again" / location off | handled — never re-prompts; note with Open settings / Choose area | `home_test.dart` "never prompt…", "\"don't ask again\"…" |
| S3-2 | Customer outside Bhubaneswar | handled — "You seem to be outside Bhubaneswar", area unchanged | `outside the city…`, `discovery_test.dart` |
| S3-3 | Search with `%` or `_` | handled — escaped, literal | `discovery.test.sql` "a % in the query is literal" |
| S3-4 | Draft/suspended shop in customer lists (incl. for its own owner) | handled — live only | `discovery.test.sql` |
| S3-5 | Shops load fails / offline | handled — error with retry; offline banner | `a failed load offers retry` |
| S3-6 | Filters match no shop | handled — "No shops match these filters · Try turning a filter off" | `filters with no match say so` |
| S3-7 | Filters sheet closed without "Show shops" | handled — nothing changes | `filters: closing the sheet changes nothing` |
| S3-8 | Paused shop with "Open now" on | handled — excluded | `discovery_test.dart` "paused shops are not open now" |
| S3-9 | Unknown sort value sent to the server | handled — recommended order | `discovery.test.sql` "an unknown sort falls back" |
| S3-10 | Shop paused, unpublished or suspended after the list loaded | handled — "This shop isn't available" | `a shop that is no longer live`, `shop_page.test.sql` |
| S3-11 | Shop without a public number | handled — Directions only | `a shop without a phone shows directions only` |
| S3-12 | No app can open call / WhatsApp / maps link | handled — toast | `a link nothing can open says so` |
| S3-13 | Shop on leave / closed Sunday / opens later today | handled — status line | `shopStatus` group |
| S3-14 | Hidden (moderated) reviews | handled — never shown or counted | `shop_page.test.sql` |
| S3-15 | Same customer reports a shop twice | handled — "already reported" | `report: … sent once`, `shop_page.test.sql` |
| S3-16 | Report sent offline | handled — sheet stays with the note | `report: offline keeps the sheet and the note` |
| S3-17 | A shop learns who reported it | prevented — shop cannot read reports | `shop_page.test.sql` |
| S3-18 | Saving fails (offline, server error) | handled — heart flips back, toast | `a failed save turns the heart back off and says so`, `a failed remove keeps the shop saved and says so` |
| S3-19 | Same shop saved twice (double tap, two devices) | handled — counts as saved | `favourites.test.sql` "a shop is saved once", repository treats 23505 as done |
| S3-20 | A saved shop is suspended or closed | handled — hidden from the list, save kept | `favourites.test.sql` "a shop that is not live drops out…" |
| S3-21 | A shop or other customers learn who saved a shop | prevented — own rows only, no admin read | `favourites.test.sql` privacy tests |
| S3-23 | 200 % text squeezes cards / price rows / shortcuts | handled — stacked layouts | `large_text_test.dart` |
| S3-24 | Server returns rows in reverse sort order | prevented — every `.order()` states direction | `query_order_test.dart` |
| S3-22 | Un-saving by mistake in Saved shops | handled — Undo puts it back in place | `removing a shop in the list hides it, and Undo…` |
| S2-G6 | Shop staff try Google | handled — button only in the customer app | `google_button_customer_app_only_and_only_when_configured` |

## Section 4 (shop onboarding)

| # | Edge case | Status | Test |
|---|---|---|---|
| S4-1 | Submit before everything is ready | prevented — error names the first missing item; the app shows the checklist | `onboarding.test.sql` "submit names the first missing item" |
| S4-2 | A rejected ID / shop proof still counts as uploaded | prevented — rejected documents don't count | `onboarding.test.sql` "a rejected ID proof does not count" |
| S4-3 | Two front photos, or a photo pointing at another shop's folder | prevented — one front + one inside, path checked against the shop | `onboarding.test.sql` |
| S4-4 | Endless work photos (two uploads racing past the cap) | prevented — 40 max, shop row locked while counting | `onboarding.test.sql` "no more than 40 work photos" |
| S4-5 | A draft shop's photos leak before approval | prevented — rows public only while live (files sit at unguessable paths) | `onboarding.test.sql` |
| S4-6 | Paused employee opens the partner app | handled — no shop listed | `onboarding.test.sql` "a paused employee has no shop to open" |
| S4-7 | Fabric-only shop has no services | handled — stock items count as the price list | `private.onboarding_checklist` |
| S4-9 | Staff open the app while the shop is still being set up | handled — a note, no checklist | `shop_home_test.dart` "staff of a shop being set up…" |
| S4-10 | Person works at two shops | handled — picker after sign-in, Switch shop in Profile | `shop_home_test.dart` "two shops…" |
| S4-11 | Pull to refresh on Home flashed the splash (shop list reloading) | prevented — the gate keeps the page while it reloads | `shop_home_test.dart` "checklist failing to load offers a retry" |
| S4-12 | Registration sent twice (retry after a timeout, double tap) | handled — same owner + name + area within 10 min returns the first shop | `onboarding.test.sql` "the same registration sent again…" |
| S4-13 | Owner registers from home, far from the shop | warned — "This spot is N km from {area}. Are you at the shop?" (not blocked) | `register_shop_test.dart` "a spot far from the chosen area…" |
| S4-14 | Phone grants only approximate location (Android 12+) | handled — explains Precise location, opens Settings; fixes worse than 100 m refused | `register_shop_test.dart` "approximate location only…" |
| S4-15 | Shop landline typed with a leading 0 | handled — stored as +91 + 10 digits | `register_shop_test.dart` "registering a shop at the shop…" |
| S4-16 | Owner has two branches | handled — a same-named shop in another area is a new shop | `onboarding.test.sql` "a same-named shop in another area…" |
| S4-8 | Owner not at the shop while registering | handled — area centre until they set the spot; doesn't block submit | `onboarding.test.sql` "location still missing" |
| S4-17 | Connection drops while saving the week's hours | prevented — the whole week is replaced in one call; a refused week leaves the old one | `shop_details.test.sql` "a refused week leaves the old week untouched" |
| S4-18 | Overlapping stretches or closing before opening | refused — in the day sheet, and by the database | `shop_tab_test.dart`, `shop_details.test.sql` "overlapping opening times…" |
| S4-19 | Leave overlapping other leave, in the past, or over 90 days | refused — before sending, and by the database | `shop_tab_test.dart` "overlapping or too long leave…", `shop_details.test.sql` |
| S4-20 | Staff try to change the shop's details or hours | prevented — note in the app; RLS / permission check in the database | `shop_tab_test.dart` "staff see a note…", `shop_details.test.sql` |
| S4-21 | Leaving the details or hours form with unsaved changes | asked — "Discard your changes?" | `shop_tab_test.dart` "leaving with unsaved changes asks first" |
| S4-22 | Home measurement switched on without a radius | refused — form error; database check | `shop_tab_test.dart`, `shop_details.test.sql` |
| S4-23 | Day sheet taller than the screen at 200 % text (Odia) | handled — sheet body scrolls | `shop_tab_test.dart` "hours editor or 200" |
| S4-24 | Manager without the owner's price switch opens the price list | read-only, says why; database refuses writes | `price_list_test.dart` "a manager without the price switch…", `price_list.test.sql` |
| S4-25 | Price changed while orders are open | new version; open orders keep their price (note on the form) | `price_list.test.sql` "a new price is a new version…" |
| S4-26 | Owner wants to delete a service that has orders | hide instead (never deleted); can show again | `price_list_test.dart` "edit the price, then hide…", `price_list.test.sql` |
| S4-27 | Festival rush or a day off for one service | one-day capacity (0 = not that day) | `price_list_test.dart` "one day with no blouses…" |
| S4-28 | Service not in the admin garment list | "Something else" with the shop's own name | `price_list_test.dart` "own name and quote-only…" |
| S4-29 | Express allowed on a service while the shop's express is off | switch disabled with "Turn on express in Shop details first" | `price_list_test.dart` "express needs the shop setting first" |
| S4-30 | A file that isn't a photo (or a renamed one) picked as a photo | refused by its bytes, says which types work | `onboarding_media_test.dart` "a file that is not a photo…", `shop_media_test.dart` |
| S4-31 | Document over 10 MB | refused before reading or uploading | `onboarding_media_test.dart` "a file over 10 MB…" |
| S4-32 | Row insert fails after the file uploaded | file deleted (no orphan) | `SupabaseShopMediaRepository.addPhoto/addDocument` (live check) |
| S4-33 | Removing or replacing a photo left the old file | fixed — select policy so Storage can delete | `storage.test.sql`, live check |
| S4-34 | Staff, customers or managers reaching documents | refused (upload and read) | `storage.test.sql`, live check |
| S4-35 | Owner picked the wrong document | upload again replaces the pending one; reviewed ones stay as history | `onboarding_media_test.dart` "documents: upload ID proof…" |
| S4-36 | Agreement accepted without reading / record stuffed with personal data | tick required; only device facts + IP kept | `onboarding_media_test.dart` "agreement…", `agreement.test.sql` |
| S4-37 | Sending for approval with items missing / by a manager | no button, says what to do / only the owner; database refuses too | `onboarding_media_test.dart`, `onboarding.test.sql` |
| S4-38 | Phone gives only an approximate location when setting it later | explains Precise location, opens Settings | `onboarding_media_test.dart` "location: approximate only…" |
| S4-39 | Guessing EMP IDs or passwords on the shop-code sign-in | same answer for every miss; locks after 5 misses per EMP ID / 15 min, 20 per address / hour | `staff.test.sql`, `staff-sign-in/handler_test.ts`, live check |
| S4-40 | Shop-code sign-in revealing the phone number | only tokens returned | `handler_test.ts` "tokens only…", live check |
| S4-41 | Removed or paused employee tries to sign in | access stops at once (no shop; password sign-in refused) | `staff.test.sql` "his access stopped at once" |
| S4-42 | Owner invites a number that already works at the shop / invites twice | refused / the new invite replaces the old | `staff.test.sql`, `staff_test.dart` |
| S4-43 | Full Aadhaar number stored | impossible: last 4 digits only, masked copy; consent required | `staff.test.sql` |
| S4-44 | Other staff or a manager opening someone's ID | refused (owner, the employee and admins only) | `staff.test.sql`, live check |
| S4-45 | Removed employee's ID kept forever | marked for deletion after 90 days; brought back = kept | `staff.test.sql`; deletion job pending (paused storage clean-up) |
| S4-46 | Forgot password | sign in with mobile + WhatsApp code, set a new one in Profile | `session_test.dart`, `staff_test.dart` |
| S4-47 | Admin without the authenticator step, or a shop owner, calls admin functions | refused (42501) | `admin_console.test.sql`, live check |
| S4-48 | Admin change without a reason | refused; the website asks for one first | `admin_console.test.sql`, `admin_test.dart` |
| S4-49 | Admin moves a shop to a status that isn't allowed | refused with the database's reason shown | `admin_test.dart` "a refused change…" |
| S4-50 | Admin edits the owner as a member / a customer's phone | refused (ownership transfer / Auth only) | `admin_console.test.sql` |
| S4-51 | First admin sign-in, lost authenticator | QR + key enrol; a half-added authenticator is replaced; lost phone = reset the factor in Supabase | `admin_test.dart` "first time…" |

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
| D-9 | "Ready by Today" reads wrong | handled — `readyBy` says "Ready today" / "Ready tomorrow" (`format_test.dart`) |
| D-10 | Day boundary must be IST, not the phone's zone (a 19:00 UTC instant is tomorrow in India) | handled — `ist_day_boundary_not_device_zone` |
| D-11 | Converting mm ↔ in/cm back and forth must not drift | handled — display rounds to tape marks, stored mm changes only on edit (`display_to_mm_round_trip_is_stable`, 200–1600 mm) |
| D-12 | Logs must not carry phone numbers, OTPs, emails or measurements | handled — redaction + field allowlist + errors by type only (`packages/core/test/core_test.dart` `log_*`) |
| D-13 | Supabase project paused / backend down while phone is online | handled — maintenance screen with retry (`packages/shell/test/startup_flow_test.dart` `backend_down_while_online_shows_maintenance`) |
| D-14 | Phone offline at launch must not lock people out | handled — app opens, offline banner shows (`offline_phone_still_gets_in`) |
| D-15 | App older than `app_config.min_version` | handled — force-update screen (`old_version_forces_update`) |
| D-16 | Dark-mode phones flashing an ivory native splash | handled — dark native splash variant |
| D-4 | Settings row at 200 % text broke the title mid-word; value + chevron didn't reach the edge (seen on the phone) | handled — `settings_value_flush_end`, `settings_value_stacks_at_large_text` |
| D-5 | Android Back on Orders/Profile closed the app instead of going Home | handled — `back_on_other_tab_returns_home` |
| D-6 | Lifting a finger after a fling scrolled the pressed card away threw in `PressScale` (setState after unmount; found by the device perf run) | handled — `press_scale_pointer_up_after_removed_does_not_throw` |
| D-7 | Settings rows stretched edge to edge in landscape | handled — `AppSpacing.contentMaxWidth` (600 dp), checked on the phone |
| D-8 | Re-grabbing a photo while it sprang back made the spring fight the finger | handled — `photo_viewer_catch_mid_spring_follows_finger` |
| D-9 | A quick short flick didn't close the photo viewer; a tiny jiggle must not either | handled — `photo_viewer_flick_dismisses_without_reaching_threshold`, `photo_viewer_drag_down_dismisses` |

## Section 5 (quick jobs, chat, notifications)

| # | Edge case | Status | Test |
|---|---|---|---|
| S5-1 | Shop changes its discount or pickup fee after a booking → booked orders keep the old one | handled (database) | `bookings_chat.test.sql` "a later discount change does not touch booked orders" |
| S5-2 | Final weight differs from the estimate → bill recomputed on the final amount | handled (database) | `bookings_chat.test.sql` "final bill: 260 - 26 + 30 = Rs 264" |
| S5-3 | Duplicate notifications from quick replies or retries (spec #56) → one per person and event within 10 min | handled (database) | `bookings_chat.test.sql` "the customer is notified once for two quick replies", "the same one within 10 minutes is not" |
| S5-4 | Notification for a deleted account (spec #57) → removed with the account | handled by design — `notifications.user_id` cascades on delete | — |
| S5-5 | Quiet hours (spec #58) → non-urgent pushes wait until 08:00 IST | handled (database); sending is step 3 | `bookings_chat.test.sql` "non-urgent pushes wait for 08:00 IST during quiet hours" |
| S5-6 | Phone passed to someone else → the old account stops getting its pushes | handled (database) | `bookings_chat.test.sql` "the previous person no longer gets that phone's pushes" |
| S5-7 | Chat after the order ends → closes after 7 days | handled (database) | `bookings_chat.test.sql` "the order chat closes 7 days after the order ends" |
| S5-8 | Sending a photo someone else uploaded, or one never uploaded | handled (database) | `bookings_chat.test.sql` "nobody can send someone else's upload" |
| S5-9 | Harassment in chat → block from either side, report a message | handled (database); screens in step 4 | `bookings_chat.test.sql` blocking + reports |
| S5-10 | Customer mixes kinds of work in one request → the form keeps one kind; the server refuses mixing | handled | `booking_test.dart` "pickup by weight" (switching kind clears picks) |
| S5-11 | Chosen time passes before sending → "That time has passed", times refreshed | handled | `booking_test.dart` refusal mapping, `core/booking_test.dart` BookingRefused |
| S5-12 | Shop's earliest date moves while the form is open → request without a date lets the server decide; a later chosen date that is now too early is cleared | handled | `booking.dart` `_refreshEarliest`, `core/booking_test.dart` |
| S5-13 | Shop fully booked for 6 months → said on the form and on sending | handled | `booking_test.dart` "a refused booking says why" |
| S5-14 | Shop closes or pauses while the customer books → "isn't taking requests", shop page reloaded (no Book now) | handled | `booking_test.dart` "a paused shop has no Book now" |
| S5-15 | Pickup without an address → field error, nothing sent | handled | `booking_test.dart` "pickup by weight" |
| S5-16 | Estimate with an item priced by the shop → total "Set by the shop" | handled | `core/booking_test.dart` "an item priced by the shop leaves the total open" |
| S5-17 | Shop has no open times in the next week → said, nothing to pick | handled | `booking_screen.dart` (`noOpenTimes`) |
| S5-18 | Express or pickup not chosen → nothing added to the bill | handled | `express_addresses.test.sql` "no express chosen: nothing added", `booking_test.dart` express |
| S5-19 | Shop changes its express surcharge after booking → order keeps the old one | handled | `express_addresses.test.sql` "a later surcharge change does not touch the order" |
| S5-20 | Express for an item that doesn't allow it → not offered; server refuses | handled | `booking_screen.dart` `_expressOffered`, `core/booking_test.dart` noExpress |
| S5-21 | Cancel after the shop has the items → no cancel button; server refuses | handled | transition table (`orders.test.sql`), `booking_test.dart` cancel |
| S5-22 | Saved address deleted after booking → the order keeps its copy | handled by design (text copied onto the order) | — |
| S5-23 | More than 10 saved addresses → refused, "delete one first" | handled | `express_addresses.test.sql` "no more than 10" |
| S5-24 | Another customer reads or deletes my addresses → nothing | handled | `express_addresses.test.sql` "others cannot read them", "or delete them" |
| S5-25 | Two staff answer the same request → the second is told it was already answered | handled | transition rules + `requests_test.dart` "answered elsewhere meanwhile" |
| S5-26 | Shop doesn't answer in time → request expires, customer told + "Find another shop", shop told it missed one | handled | `request_notifications.test.sql` expired |
| S5-27 | Phone has no token / notifications denied → in-app list still works, push skipped | handled | `send-push` "skips people without one", `report_push` skipped |
| S5-28 | Uninstalled app / stale token → token removed | handled | `send-push` "forgets tokens Firebase no longer knows" |
| S5-29 | Firebase down → retried after 1 and 5 minutes, then failed (in-app still shows) | handled | `request_notifications.test.sql` retry |
| S5-30 | Shared phone: person signs out → device stops getting their pushes | handled | `signOutAndForgetDevice` |
| S5-31 | Push sender crashes mid-batch → re-claimed after 10 minutes, never sent twice in one run | handled | `claim_push_batch` (skip locked, re-claim) |
| S5-32 | Someone calls the push function directly → refused without the shared secret | handled | `send-push` "refuses calls without the shared secret" |
| S5-33 | Customer sends several messages in a row → one question for the reply rate | handled | `chat_lists.test.sql` reply rate |
| S5-34 | Another shop or a signed-out visitor lists a shop's chats → refused | handled | `chat_lists.test.sql` |
| S5-35 | Reporting your own message → not offered (server refuses too) | handled | `booking_test.dart` "Ask the shop…" |
| S5-36 | Same message reported twice → "already reported" | handled | `report_chat_message` + `ChatRepository.report` ConflictFailure |
| S5-37 | Chat photo link expires / fails → "Photo not available", no crash | handled | `_ChatPhoto` errorBuilder |
| S5-38 | Sending too fast (20 a minute) → "wait a minute" | handled | `send_chat_message` rate limit + `ChatProblem.tooFast` |
| S5-39 | Weight or count differs from the estimate (spec) → final from the counter; up to 15 % straight through | handled | `shop_counter.test.sql` "up to 15 %" |
| S5-40 | More than 15 % over → reason + customer approval before work starts | handled | `shop_counter.test.sql` approval, `counter_test.dart`, `booking_test.dart` approve |
| S5-41 | Item priced at the shop has no price at the counter → can't receive | handled | `shop_counter.test.sql` "needs its price", `counter_test.dart` |
| S5-42 | Counter tries to change a fixed price → refused | handled | `shop_counter.test.sql` "fixed price" |
| S5-43 | Damage found on receipt → damage photo kept with the order | handled | `counter_test.dart` damage photo |
| S5-44 | Staff marks ready by mistake → owner undoes within 30 minutes; staff can't | handled | `shop_counter.test.sql`, `counter_test.dart` undo |
| S5-45 | Ready date slips → shop gives a reason, customer is told, counts against on-time | handled | `shop_counter.test.sql` ready date |
| S5-46 | Something goes wrong with an order (late, damaged, lost, overcharged, no-show) → report to Dwaartak with photos, status shown | handled | `order_issues.test.sql`, `booking_test.dart` "help: report a problem" |
| S5-47 | A second report while one is open → "already open" | handled | `order_issues.test.sql` |
| S5-48 | Attaching someone else's photo to a report → refused | handled | `order_issues.test.sql` "own uploads" |
| S5-49 | Shop reads the customer's report → no | handled | `order_issues.test.sql` "the shop isn't shown the report" |
| S5-50 | Damage noted at receipt → customer sees it on the order | handled | `booking_test.dart` order page |
| S5-51 | No UPI app on the phone / on a computer → copy the UPI ID | handled | `pay_screen.dart` copy + "No UPI app found" toast |
| S5-52 | Shop has no UPI ID → "pay in cash at the shop" | handled | `booking_test.dart` "no UPI ID" |
| S5-53 | Shop collects a different amount than the bill (rounding) → allowed, shown as a hint | handled | `_HandOverSheet` amountDiffers |
| S5-54 | Customer never confirms collection → completes after 72 hours | handled | `timers_metrics.test.sql` |
| S5-55 | Problem after collection → order on hold, no auto-complete, no commission | handled | `collection.test.sql` "something's wrong" |
| S5-56 | Only approximate location allowed → can't add an exact spot; says to turn on Precise location | handled | `booking_test.dart` "location not allowed" |
| S5-57 | Exact spot is personal data → only the order's shop sees it; cleared after 7 days | handled | `pickup_location.test.sql` |
| S5-58 | Admin resolves a problem on an order on hold → order completed, commission recorded | handled | `admin_orders.test.sql` |
| S5-59 | Admin reads a chat that nobody reported → not possible | handled | `can_see_thread` (step 1), `bookings_chat.test.sql` |
| S5-60 | Admin changes a shop's discount → booked orders keep theirs; audited | handled | `admin_orders.test.sql`, S5-1 |
| S5-61 | Admin pages without MFA → refused | handled | `admin_orders.test.sql` "admins need MFA" |
| S5-62 | Shop owner wants to book as a customer → Profile → Switch to customer mode (remembered) | handled | `mode_test` shop_owner_switches_both_ways_and_it_is_remembered |
| S5-63 | Customer taps "Register your shop" by mistake → Back to customer mode | handled | `mode_test` customer_without_shop_registers_from_profile_and_can_go_back |
| S5-64 | Staff on a shared shop phone (shop code sign-in) → never customer mode | handled | `mode_test` shared_shop_phone_session_stays_in_shop_mode |
| S5-65 | Push for the other mode tapped → that mode opens, then the order/chat | handled | `mode_test` tapping_a_shop_push_in_customer_mode_opens_shop_mode |
| S5-66 | One device, both modes → one token gets both audiences; old app tokens only their own | handled | `one_app_push.test.sql` |
| S5-67 | Person works at several shops → Switch to shop mode shows the count, then the picker | handled | `mode_test` several_shops_show_a_count_then_the_picker |
| S5-68 | Shop's go-live month → no fee; billing from the next month | handled | `monthly_fee.test.sql` "the go-live month is free" |
| S5-69 | Owner on an old app accepts the old (commission) agreement → refused; must accept v1-fee99 | handled | `monthly_fee.test.sql` "old terms can't be accepted" |
| S5-70 | Shop marks its own month paid → refused; only a super admin with MFA, with a reason, audited | handled | `monthly_fee.test.sql` |
| S5-71 | Admin marks the wrong shop paid → "Mark due again" (audited) | handled | `monthly_fee.test.sql` "undo works", admin_test |
| S5-72 | No Dwaartak UPI ID set → no pay button, "Dwaartak will tell you how to pay" | handled | shop_tab_test "no UPI ID yet" |
| S5-73 | Staff look for the fee → hidden (owner only) | handled | `monthly_fee.test.sql`, shop_tab_test "staff never see the fee" |
| S6-1 | Two customers try to take the last seat at the same time → the salon row is locked during booking and the slot re-checked; the second gets "this time was just booked" | handled | `salon_appointments.test.sql` "no third booking" |
| S6-2 | Bookings that touch but don't overlap (10:00–10:45 and 11:00) → the seat is free again at 10:45 / 11:00 | handled | `salon_appointments.test.sql` "free again at 11:00" |
| S6-3 | Two bookings inside one long window that never overlap each other → count as one seat, not two | handled | `salon_appointments.test.sql` "take one seat, not two" |
| S6-4 | Services longer than the time left before closing → that start isn't offered | handled | `salon_appointments.test.sql` "the last start is 18:00" |
| S6-5 | Holiday, past time, or more than 14 days ahead → no slots | handled | `salon_appointments.test.sql` |
| S6-6 | A start that isn't on the salon's slot interval (10:15 with 30-min slots) → refused | handled | `salon_appointments.test.sql` |
| S6-7 | Customer double-books themselves (any salon) → refused | handled | `salon_appointments.test.sql` "two places at once" |
| S6-8 | Salon offer and coupon together → refused (one per booking) | handled | `salon_appointments.test.sql` |
| S6-9 | Off-peak offer, then the booking is moved outside its hours → the offer is dropped and the app is told | handled | `salon_appointments.test.sql` "afternoon offer is dropped" |
| S6-10 | Coupon the salon hasn't accepted, used twice, first-booking only, or used up → refused, with the reason on the offers page | handled | `salon_appointments.test.sql` |
| S6-11 | "From ₹X" service costs more at the salon → the shop enters the final amount; the offer is worked out again on it | handled | `salon_appointments.test.sql` "Rs 600 paid by UPI" |
| S6-12 | Customer cancels within 2 h → allowed but flagged late (no penalty in v1); after the start → refused | handled | `salon_appointments.test.sql` "flagged late" |
| S6-13 | Customer moves a booking within 2 h → refused (chat with the salon) | handled | `salon_appointments.test.sql` |
| S6-14 | Shop marks a no-show too early (< 15 min after the start) → refused; by mistake → can be closed the same day | handled | `salon_appointments.test.sql` |
| S6-15 | Shop never marks the visit → system no-show 1 h after the slot; arrived but never closed → completed 6 h after | handled | `salon_appointments.test.sql` |
| S6-16 | Booked within 15 minutes of the slot → no reminder (they just booked); otherwise exactly one reminder 2 h before | handled | `salon_appointments.test.sql` "one reminder only" |
| S6-17 | Walk-ins or a break → the salon blocks the time; customers never see blocked time | handled | `salon_appointments.test.sql` |
| S6-18 | Salon changes a service's duration after bookings exist → new service version; old bookings keep their length | handled | `salon_appointments.test.sql` "a new duration is a new version" |
| S6-19 | A salon tries to offer Tailoring (at registration or later) → refused | handled | `salon_setup.test.sql` "a salon cannot offer tailoring", "cannot add a tailoring category later" |
| S6-20 | A tailor tries to become a salon, or a salon drops its kind → refused | handled | `salon_setup.test.sql` "a tailor cannot turn into a salon", "a salon cannot drop its kind" |
| S6-21 | Salon registers without saying who it serves → asked, nothing sent | handled | `salon_setup.test.sql` "a salon says who it serves"; `register_shop_test.dart` "a salon: kind, who it serves…" |
| S6-22 | Owner switches the kind from salon to tailor mid-registration → salon categories already ticked are dropped | handled | `register_shop_test.dart` "switching from salon to tailor drops the salon categories" |
| S6-23 | Staff (not owner/manager) tries to change the shop kind → nothing changes | handled | `salon_setup.test.sql` "staff cannot change the kind of shop" |
| S6-24 | Salon service saved without who it's for or a name → asked, nothing saved | handled | `salon_setup_test.dart` "own service: name, price and who it is for are asked for" |
