# LUMINA PIXEL — Harmony Ads setup

## Implemented provider

Harmony Ads uses Google's official Flutter Google Mobile Ads SDK on Android and
iOS. The shared Dart service and bottom banner are in:

- `lib/harmony_ads/harmony_ads_config.dart`
- `lib/harmony_ads/harmony_ads_service.dart`
- `lib/harmony_ads/harmony_ads_banner.dart`

The plugin does not support web or desktop. Those platforms render no ad slot.

## Safe development configuration

The repository currently uses Google's public sample AdMob app IDs in the
native project files and public test banner unit IDs in Dart. These are test
identifiers, not LUMINA PIXEL publisher credentials. Keep test IDs during
development and device testing.

## Production credentials still required

Create/verify an AdMob publisher account and register separate Android and iOS
apps. Replace:

- Android app ID in `android/app/src/main/AndroidManifest.xml`
- iOS app ID in `ios/Runner/Info.plist`
- Android banner unit ID using
  `--dart-define=ADMOB_ANDROID_BANNER_ID=ca-app-pub-.../... `
- iOS banner unit ID using
  `--dart-define=ADMOB_IOS_BANNER_ID=ca-app-pub-.../... `

Do not publish with Google's sample test IDs. Do not use live IDs for local
testing. The current native app IDs are sample test IDs so native SDK startup
does not fail due to a missing app ID.

## Refresh and offline behaviour

AdMob refresh is configured in the AdMob ad-unit settings. The SDK respects
the provider's configured refresh cadence while the banner is visible. Harmony
Ads deliberately does not run a client-side 60-second timer or rotate ads
itself; configure 60 seconds in AdMob only if that cadence is offered and
permitted for the account, region, format and policy. Otherwise leave the
provider's permitted setting in control.

No ad creative is persisted by this app. An already-loaded SDK banner may
remain mounted while the device briefly loses connectivity, but Harmony Ads
does not claim offline impressions, manufacture impression callbacks, or
persist expired cached ads. A fresh provider request is attempted on
reconnection/resume when no banner is currently loaded. Only provider
callbacks are authoritative for impressions and paid events.

## Privacy and reporting

The Google UMP consent update/form flow runs before ad requests. A privacy
options entry point can be exposed using
`HarmonyAdsService.privacyOptionsRequired()` and
`HarmonyAdsService.showPrivacyOptions()` when the AdMob account config
requires it. iOS includes the App Tracking Transparency usage explanation;
tracking authorization is not forced, and non-personalized/limited ads remain
subject to Google's consent and policy handling.

No owner revenue dashboard or local earnings ledger is fabricated. Verified
impressions, estimated earnings and finalized payouts must be read from the
AdMob reporting API using a secured server-side owner account. Do not place
AdMob API refresh tokens or owner credentials in the mobile app.

## Layout

The banner is inserted below the editor bottom navigation inside the app's
safe-area body. It cannot overlay the canvas or controls. A compact bottom slot
is reserved so the canvas does not jump when an ad loads; when no ad fills, the
slot remains an unadorned app-background area with no placeholder creative.
