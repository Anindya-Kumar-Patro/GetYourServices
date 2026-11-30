# gys_core

App plumbing shared by the customer, partner and admin apps.

- `AppConfig.fromEnvironment()`: validated `--dart-define-from-file=.env.<flavor>` values (see `.env.example`); override `appConfigProvider` in `main()`.
- `initSupabase(config)` then `supabaseClientProvider`.
- `isOnlineProvider`: network present (a hint; trust request failures).
- `Result<T>` / `AppFailure`: repositories return results; `AppFailure.from(error)` maps IO, auth and Postgres errors.
- `Log`: never logs personal data. Only allow-listed fields pass; free text is scrubbed.
