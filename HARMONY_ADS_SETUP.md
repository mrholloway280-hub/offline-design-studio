# LUMINA PIXEL — Harmony Ads setup

## Official SDK and app configuration

The existing Flutter app uses Google's official `google_mobile_ads` Flutter plugin,
which bridges to the native Google Mobile Ads SDK on Android and iOS. The
dependencies are declared in `pubspec.yaml`; do not add a second native SDK
dependency alongside the plugin.

The publisher-supplied native app IDs are configured separately:

- Android manifest: `ca-app-pub-1560027779835012~1903209105`
- iOS Info.plist: `ca-app-pub-1560027779835012~9474577364`

The banner IDs are platform-separated in
`lib/harmony_ads/harmony_ads_config.dart`:

- Android production: `ca-app-pub-1560027779835012/7392027866`
- iOS production: `ca-app-pub-1560027779835012/4824885919`

## Development and production

Development is the default and uses Google's official test banner units.
Keep this mode for local development, CI, and device testing.

For a production build, explicitly set:

```sh
flutter build appbundle --dart-define=ADMOB_ENV=production
flutter build ipa --dart-define=ADMOB_ENV=production
```

Optional per-platform overrides are available through
`ADMOB_ANDROID_BANNER_ID` and `ADMOB_IOS_BANNER_ID`. The native App IDs above
are the publisher-provided IDs for the corresponding registered apps.

## Placement and lifecycle

The compact adaptive banner is docked only below the editor workspace, in
normal layout flow. The editor's SafeArea owns system inset handling; the ad
widget does not add a second home-indicator inset. No fullscreen, popup, or
floating ads are implemented. The slot collapses when no ad is available,
except for the compact privacy-options affordance when required.

## Refresh and offline

AdMob refresh is configured in the AdMob ad-unit settings. Harmony Ads does
not run a client-side refresh timer. Configure a 60-second cadence only if
AdMob offers and permits it for this account, region and format.

The app does not persist ad creatives or claim offline impressions. A
previously loaded SDK view may remain visible briefly through connectivity
loss; no offline impression or revenue is fabricated. A new request is
attempted on reconnection/resume when no banner is loaded. Only provider
callbacks are authoritative for impressions and paid events.

## Consent and tracking

Google UMP consent information and required consent form handling run before
requests. A privacy-options entry point is shown when UMP reports it is
required. iOS includes the ATT purpose string and requests authorization only
when the status is undetermined; declining tracking does not block ordinary
app use. Verify the published privacy policy, UMP message configuration,
Data Safety/App Privacy disclosures and regional settings in the publisher
console before release.

## Revenue dashboard

No revenue dashboard is included in the client. Estimated/finalized earnings,
valid impressions, clicks and eCPM must be fetched server-side through the
AdMob reporting API with owner authentication. Never ship service-account
keys, OAuth refresh tokens or administrative credentials in the app. Backend
and dashboard remain a separate release item.

## Release validation still required

Build and widget tests can run in CI, but physical Android/iOS devices,
real consent geography, live ad eligibility, actual impressions, offline
radio transitions and device safe-area behaviour must be validated on
representative hardware. Never click live ads during testing.
