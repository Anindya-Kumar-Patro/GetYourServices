# One app: customer and shop modes (approved 2026-12-21)

The user's request: two apps need two sets of testers (Play's closed test is per app: 12 testers for 14 days on a new personal account) and shop owners also want to be customers. Decided (user, 2026-12-21):

- **One app, "Dwaartak"** (`in.dwaartak.app`), switching in Profile: "Switch to shop" / "Switch to customer" (like Airbnb hosting). With several shops, pick one. People without a shop see "Register your shop" in customer Profile.
- **Now, before Section 6.**
- **Web:** one `/app/` with the same switch; `/pro/` redirects to `/app/?mode=shop`; the website's "Sign in as partner" opens shop mode.

## Defaults (say if any should differ)

- Opens in the mode used last on this device. The very first time: customer mode, unless the account only works at a shop and has never been a customer (then shop mode).
- Staff who sign in with the shop code + EMP ID + password (no verified mobile) stay in shop mode: customer mode needs a verified mobile.
- A shop person can book other shops as a customer; they still can't ask or book their own shop (existing rule).
- Notifications reach the one app for both modes. The bell shows the current mode's; the Switch tile shows a count of unread ones in the other mode. Tapping a notification or a push opens its mode.
- The "Dwaartak Pro" dev app on your phone is retired: uninstall it after step 4.

## Steps

| # | Step | What it delivers |
|---|---|---|
| 1 ✅ | Shop screens into a package | `packages/shop` (gys_shop) holds everything in `apps/partner/lib/src` and its tests; the Pro app becomes a thin wrapper for one step. No visible change. |
| 2 ✅ | Modes in the shell | `appModeProvider` (customer / shop, remembered), the shell picks tabs, sign-in and setup flow by mode; Profile switch tiles and "Register your shop"; shop-code sign-in offered on the sign-in screen. |
| 3 ✅ | Push and notifications for both modes | One device token for both audiences (migration + Edge Function), the bell per mode, unread count on the Switch tile, taps open the right mode. |
| 4 ✅ | Retire the Pro app | `apps/partner` removed; one Android app and one APK in CI; one web app at `/app/` (`?mode=shop`), `/pro/` redirect, website buttons; Firebase, docs, store notes. |
| 5 | Check | All tests and goldens, dark / 200 % / en·or·hi on the switch, phone check. **→ stop for review.** |

## Done (2026-12-21)

- Steps 1–4 ✅. `packages/shop` holds the shop screens; `apps/partner` is gone. The one app (`apps/customer`, `in.dwaartak.app`, "Dwaartak") passes `shopTabs` to `GysShellApp`, which switches by `appModeProvider`.
- Database: `20261221100803_one_app_push.sql` (tokens with app `both` get every audience) — pushed to dev; pgTAP `one_app_push` (6).
- Tests: shell `mode_test` (13): register from Profile and back, switch both ways and remembered, several shops → picker, first launch for a shop person, shared shop phone stays in shop mode, `?mode=shop`, shop-code link on sign-in, no switch in a single-role app, 200 % text, unread count on the tile, device registers as `both`, a shop push in customer mode opens shop mode.
- Known, minor: on the web, reloading a page opened with `?mode=shop` opens shop mode again even after switching (the link wins on each load); fine for now.
- Your side: uninstall "Dwaartak Pro dev" from your phone. Firebase: the shop Android app (`in.dwaartak.pro`) can be deleted from the Firebase project; `FIREBASE_ANDROID_APP_ID_PARTNER` is no longer read (remove it from `.env.dev` and the repository variables when convenient).
