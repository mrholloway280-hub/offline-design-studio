# LUMINA PIXEL account system

## Live Supabase project

- Project: LUMINA PIXEL
- Project ref: `dtsmfhyupobhhjmptwdv`
- Region: `eu-west-1`
- Project URL: `https://dtsmfhyupobhhjmptwdv.supabase.co`
- The publishable key is public client configuration. Never put a service-role key in the app or repository.

## Backend provisioned

The Supabase project is active. Migration `202612220002_lumina_pixel_accounts.sql` creates:
- `lumina_profiles` for minimal account data.
- `lumina_usage_events` for allowlisted product analytics.
- Row Level Security so users access their own records and only a trusted owner claim can read all account/event records.
- An Auth trigger to create/update profiles after signup or email change.

Owner authorization reads only trusted Auth `app_metadata.lumina_role = owner`. Never authorize using client-editable user metadata.

## Remaining app activation steps

1. Add the Supabase Flutter client using the project URL and publishable key as build-time public configuration.
2. Implement signup, login, email verification, password reset, consent management and logout. Keep offline guest editing available.
3. Implement the owner dashboard with RLS enforcement and registration/usage summaries.
4. Assign the sole owner's claim through a trusted Supabase Auth Admin API environment only. Never expose the service-role key in Flutter, GitHub source, or public web builds.
5. Configure email templates, redirect URLs and production deep links.
6. Test signup, RLS isolation, analytics consent, owner access and account deletion before release.

## Privacy requirements

Analytics is opt-in. Do not collect passwords, private design content, imported files, precise location, contacts or advertising identifiers. Add consent withdrawal, account deletion and data export before public launch, and define a retention period.

## Owner setup still required

The sole owner's email address has not yet been supplied. Do not guess or assign the owner claim to an arbitrary account.
