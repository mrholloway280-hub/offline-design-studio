# Offline Design Studio

An offline-first graphic design application targeting Android and Windows.

## Current status
This repository contains the first Flutter workspace scaffold: responsive application shell, canvas preview, basic layer selection, and add/delete layer interactions. This is an early foundation, not a completed editor.

## Requirements
- Flutter stable (Dart 3.3 or newer)
- Android SDK for Android builds
- Windows desktop development toolchain for Windows builds

## Run locally
```bash
flutter pub get
flutter run
```

For Windows desktop:
```bash
flutter config --enable-windows-desktop
flutter run -d windows
```

## Planned development
1. Document model, canvas coordinate system, selection and transforms
2. Text editing, typography controls, shapes and image import
3. Layers, grouping, locking, visibility, undo/redo and autosave
4. Offline project storage and asset management
5. High-resolution PNG/JPEG and vector/PDF export
6. Performance, accessibility, automated tests and platform packaging

## Product principles
- Offline-first operation
- Editable, non-destructive design objects
- Responsive Android and Windows experiences
- Original implementation and visual assets
- No dependency on proprietary PixelLab code or branding
