# VELTRIX STUDIO account system setup

This repository now includes the first backend foundation for accounts and owner-only reporting.

## Architecture

- Supabase Auth manages passwords, verification, sessions and password resets.
- `veltrix_profiles` stores minimal account profile data.
- `veltrix_usage_events` stores a small allowlist of product events only after analytics consent.
- Row Level Security allows users to read/update only their own profile and read their own events.
- The owner dashboard may read all profiles and events only when the authenticated JWT contains the trusted server-set claim `app_metadata.veltrix_role = owner`.
- Client-editable user metadata is never used for authorization. Do not expose the Supabase service-role key in the app or repository.

## Required setup (owner action)

1. Create a Supabase project dedicated to VELTRIX STUDIO.
2. In Supabase SQL Editor, run `supabase/migrations/202612220001_account_insights.sql`.
3. In Authentication settings, enable email/password and email confirmation. Configure the production redirect URLs for the web app and mobile deep links before release.
4. Create your owner account using the normal sign-up flow.
5. From a trusted server-side environment only, assign that account the custom Auth **app_metadata** claim `{"veltrix_role":"owner"}` using the Supabase Auth Admin API. Never set this claim through a client-side profile form. Do not put the service-role key in Flutter, GitHub source, or a public web build.
6. Keep the project URL and publishable/anon key in build-time configuration (for example `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_ANON_KEY=...`). These are public client configuration values; database security must rely on RLS, not key secrecy.

## Privacy defaults

- Guest/offline editing remains available.
- Analytics is opt-in. Do not emit usage events before consent.
- Do not collect passwords, design contents, imported files, precise location, contacts or advertising identifiers.
- Provide a privacy notice, consent withdrawal, account deletion and data access/export workflow before public launch.
- Define and publish a retention period for analytics records.

## Current implementation status

The database schema and access-control policies are prepared. The live Supabase project, owner account claim, authentication screens, analytics event client and dashboard cannot be activated until the owner supplies the Supabase project URL, publishable/anon key, and the email address to designate as the sole owner. No credentials or owner identity are hard-coded in this repository.
