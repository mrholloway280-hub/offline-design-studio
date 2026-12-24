# LUMINA PIXEL

Create Without Limits. A premium, offline-first graphic design studio built with Flutter for web, Android, iOS, Windows, macOS and Linux.

## Open the application

**Live web application:** https://mrholloway280-hub.github.io/offline-design-studio/

Open the link in a modern browser on your phone, tablet or computer. On supported mobile browsers, use **Add to Home Screen** / **Install app** to create an app shortcut.

The editor supports offline use. Online account, onboarding, consented activity analytics and the private owner dashboard require a working Supabase connection and an internet connection. If account services are unavailable, the offline editor remains accessible.

## Account and onboarding

Create an account or sign in through the LUMINA PIXEL account screen. New accounts complete the profile and creative-workspace onboarding before entering the editor. Keep your sign-in details private.

## Owner dashboard

The owner dashboard is restricted to the account whose Supabase Auth app metadata contains the verified `lumina_role=owner` claim. It is not available to ordinary registered users. After signing in with the verified owner account, open **More tools** in the editor and select **Owner dashboard**.

Reward balances and revenue figures are not guaranteed earnings. Activity points are separate from funded redeemable points. Only imported/verified settled advertising revenue can fund withdrawals; AdMob paid-event callbacks are estimates and are not settlement reports. Withdrawals remain subject to owner approval and a configured payout provider.

## Editor capabilities

- Responsive editing workspace for phones, tablets and desktop.
- Editable text layers, typography, font library, text styling, gradients, outlines and shadows.
- Shape creation and editing with fill and outline controls.
- Image import, transform, rotation, opacity, image adjustments and erasing tools.
- Canvas sizing, colour and gradient controls.
- Object selection, drag positioning, resize and rotation handles, snapping, alignment, layer visibility, locking, duplication, grouping and deletion.
- Undo and redo for supported edits.
- Local project library, editable project import/export, PNG export and SVG export.
- Offline-first core editing.

## Storage and privacy

Projects are stored locally on the current device/browser and are not automatically synchronized between devices. Export important artwork and keep backup copies. Online activity analytics are consent-based; analytics events are not a substitute for visitor-wide anonymous traffic analytics.

## Build locally

Install Flutter stable and the relevant platform toolchains.

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Android:

```bash
flutter build apk --release
```

Windows:

```bash
flutter config --enable-windows-desktop
flutter build windows --release
```

iOS (macOS with Xcode required):

```bash
flutter build ios --release --no-codesign
```

## Builds and downloads

See [GitHub Actions](https://github.com/mrholloway280-hub/offline-design-studio/actions) for current build status and downloadable artifacts. Download an APK only from a successful Android build for the latest commit. An Actions APK is for testing; it is not automatically a Play Store release.

## Publishing requirements

- **Google Play:** final application ID, private release signing key and Play App Signing setup.
- **Apple App Store:** Apple Developer account, signing certificate, provisioning profile and App Store Connect record.
- **Windows distribution:** package the Windows release output; code signing is recommended.

Never commit signing keys, passwords, provisioning profiles or API secrets to this repository.
