# LUMINA PIXEL account system

## Live Supabase project

- Project: LUMINA PIXEL
- Project ref: `dtsmfhyupobhhjmptwdv`
- Region: `eu-west-1`
- Project URL: `https://dtsmfhyupobhhjmptwdv.supabase.co`
- Flutter uses the public publishable key. Never place a Supabase secret/service-role key in the app or repository.

## Implemented

- `supabase_flutter` is integrated into the Flutter app.
- Email/password registration, sign-in, and password reset screens are available.
- Email confirmation is required by the hosted Supabase Auth configuration.
- Users can continue into the editor offline without registering.
- A minimal profile is created automatically when a user registers.
- Usage analytics are opt-in; the account hub provides a consent toggle and only records the app-open event after consent.
- The owner account hub includes a registration report and recent usage summary.
- Row Level Security restricts users to their own profile and events.
- The owner claim is trusted only from Auth `app_metadata.lumina_role = owner`.

## Sole owner assignment

The verified owner email is `mrholloway280@gmail.com`. A database-side Auth trigger grants `lumina_role=owner` only after this exact email is verified. If the email changes away from the designated address, the trigger removes the owner claim. The user must sign in again after email confirmation so the refreshed JWT contains the owner claim.

No dashboard or client form can grant owner privileges. Never authorize from user-editable metadata.

## Build configuration

Default project URL and publishable key are already set in `lib/main.dart`. They are public client values. They can be overridden at build time with:
- `--dart-define=SUPABASE_URL=...`
- `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`

## Remaining before public launch

1. Confirm email delivery and configure production redirect URLs/deep links.
2. Run an actual signup and email confirmation with the designated owner email.
3. Sign in again and verify that the owner dashboard opens and ordinary accounts cannot access it.
4. Expand event instrumentation to project saves/exports/tool usage only where analytics consent is enabled.
5. Add account deletion and data export workflows, and define an analytics retention period.

## Privacy

Analytics is opt-in. Do not collect passwords, private design content, imported files, precise location, contacts or advertising identifiers. Offline editing remains available without an account.
