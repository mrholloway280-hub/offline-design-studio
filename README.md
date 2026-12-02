# Offline Design Studio

An offline-first graphic design editor built with Flutter. The first public preview is designed to run in a mobile browser, desktop browser, and native Android, iOS and Windows builds.

## Start using the web preview

After the GitHub Actions deployment completes, open:

https://mrholloway280-hub.github.io/offline-design-studio/

On Android or iPhone, open the link in your browser and use **Add to Home Screen** / **Install app** when offered. The app is designed to keep projects in local device/browser storage; no account or server database is required for the local editor.

## Current editor features

- Compact mobile workspace based on the supplied editor reference, with blue two-row toolbar, central white canvas, project/preset tray and bottom tool navigation.
- Responsive wider workspace for desktop.
- Editable text layers with font family selection, bold/italic, alignment, letter spacing, outline, shadow, opacity, font size and colour controls.
- Canvas object selection and drag positioning.
- Rectangle, circle, triangle, star and polygon shape objects with editable fill and outline colours/width.
- Image import from the device or computer, horizontal flip, rotation, scaling, opacity, brightness, contrast, saturation, blur and live colour looks (monochrome, warm, cool, vintage and invert).
- Canvas background colour controls and editable two-colour gradient presets (ivory, midnight, sunset, ocean and violet), saved with the project.
- Layer visibility, locking, duplication and deletion.
- Undo/redo history for supported editing operations.
- Rotate and scale selected objects.
- Local project library saved on the current device/browser.
- Import existing Design Studio JSON project files.
- High-resolution PNG export.

## Build locally

Install Flutter stable and the platform toolchains.

```bash
flutter pub get
flutter run -d chrome
```

Android:

```bash
flutter run -d android
```

Windows:

```bash
flutter config --enable-windows-desktop
flutter run -d windows
```

## Free hosting

The repository is public and uses GitHub Actions to build the Flutter web release and publish the static site to GitHub Pages. GitHub Pages is free for public repositories. The workflow also runs Flutter analysis and widget tests and builds native platform releases.

## Project storage

Projects are saved locally on the device/browser using shared preferences. They are not automatically synced between devices. Export important PNGs and keep backup copies of project files when moving between devices. Browser storage can be cleared by the browser or device, so do not treat it as the only backup.

## Development status

This is an early usable preview, not yet a finished professional-grade design suite. Advanced typography, masks, more image retouching tools, custom gradient direction/stops, production-quality effects, PDF/SVG export, cloud sync, collaboration, templates, and a complete asset library remain planned upgrade work. Current image looks are non-destructive colour filters; they are not a replacement for a full retouching/filter engine. The web build and each native platform build must pass CI before being described as release-ready.

## Product principles

- Offline-first operation for the core editor.
- Editable, non-destructive design objects.
- Responsive Android, iOS, web and Windows experiences.
- Original implementation and visual assets.
- No proprietary PixelLab code, logo or assets.
