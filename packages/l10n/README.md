# gys_l10n

Strings in English, Odia and Hindi, plus Indian formatting.

- Edit `lib/l10n/app_en.arb` (with a description), add the same key to `app_or.arb` and `app_hi.arb` with `"@key": {"description": "TODO(l10n-review): machine draft"}`, then run `flutter gen-l10n` here and commit the generated files.
- In apps: `localizationsDelegates: GysLocales.delegates`, `supportedLocales: GysLocales.supported`, then `context.l10n.bookVisit`.
- `GysFormat(context.l10n)`: `rupees(paise)`, `fromPrice`, `perKg`, `day`, `time`, `readyBy` (all IST).
- `Measurements`: mm ↔ in/cm for display; store mm.
