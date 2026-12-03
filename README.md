# VELTRIX STUDIO

Create Without Limits. A premium, offline-first graphic design editor built with Flutter for web, Android, iOS and Windows.

## Use the live web app

**Web preview:** https://mrholloway280-hub.github.io/offline-design-studio/

Open the link on a phone, tablet or computer. On supported mobile browsers, use **Add to Home Screen** / **Install app** to install the web app.

## Editor capabilities

- Spacious, responsive editing workspace with mobile tool panels and a wider desktop layout.
- Text layers with editable content, font size, colour, built-in fonts, imported TTF/OTF fonts, downloadable font library, bold, italic, alignment, letter spacing, opacity and uppercase transformation.
- Advanced typography: two-colour gradient fill, text background with padding and rounded corners, shadow blur and outline stroke.
- Shape tools for rectangles, circles, triangles, stars and polygons, with fill and outline controls.
- Image import with flip, rotation, scale, opacity, brightness, contrast, saturation, blur and colour looks.
- Canvas colour and gradient presets.
- Object selection, direct drag positioning, resize and rotation handles, snapping guides, alignment controls, layer visibility, locking, duplication, grouping and deletion.
- Undo and redo for supported edits.
- Local project library, editable JSON project import/export, clean 1080 × 1080 PNG export and editable SVG export.
- Local-first operation: project data is stored on the current device/browser; no account or cloud database is required for the offline editor.

## Important storage notes

Projects are stored locally and are **not automatically synced** between devices. Browser or device storage can be cleared by the operating system or user. Export important artwork and keep copies of project files.

The editor does not currently provide cloud accounts, cross-device sync, collaboration, team workspaces or server-side backups.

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

## Continuous integration

GitHub Actions runs Flutter analysis and widget tests, prepares platform projects, and builds Android, iOS, Windows and web targets. The web build is deployed to GitHub Pages after a successful build.

See [GitHub Actions](https://github.com/mrholloway280-hub/offline-design-studio/actions) for current results and downloadable build artifacts.

## Privacy

See [PRIVACY.md](PRIVACY.md) for the local-storage and font-download privacy notice.

## Publishing requirements

The live web app can be shared as a browser-based product. Publishing native apps to stores requires additional platform-specific release work:

- **Google Play:** a unique final application ID and a private release signing key / Play App Signing setup. A debug-signed APK is for testing and is not a Play Store release.
- **Apple App Store:** an Apple Developer account, signing certificate, provisioning profile, App Store Connect app record and a signed archive.
- **Windows distribution:** package the Windows release output; code signing is recommended for public distribution.

Never commit signing keys, passwords, provisioning profiles or API secrets to this repository.

## Product principles

- Offline-first core editing.
- Editable design objects and local project files.
- Responsive phone, tablet and desktop experiences.
- Original implementation and visual identity; no proprietary PixelLab code, logo or assets.
