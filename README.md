# Offline Design Studio

An offline-first graphic design application built with Flutter for Android, iOS and Windows.

## Current implementation

The repository is an active development build. The current editor includes:

- Compact mobile editor workspace with canvas, toolbar, preset strip and bottom tool navigation.
- Responsive wider layout for desktop.
- Editable text layers with text entry, size and colour controls.
- Canvas selection and drag positioning.
- Rectangle, circle, triangle, star and polygon shape layers.
- Image import through the platform file picker.
- Layer visibility, locking, duplication and deletion.
- Undo/redo history for recorded edits.
- Local JSON project save and open.
- High-resolution PNG canvas export.

## Run the application

Install Flutter stable and the platform toolchains.

```bash
flutter pub get
flutter run
```

For Windows:

```bash
flutter config --enable-windows-desktop
flutter run -d windows
```

## Project files

Projects are saved as JSON documents in the app's documents directory under `DesignStudio/projects`. Use **my projects** to open an existing project file. The Save button writes a new project file.

## Export

Use the Share button to export the current canvas as a PNG image. The platform save dialog lets you choose the destination.

## Development status

This is an early working editor foundation, not yet a finished professional design suite. More work remains on advanced typography, object transforms, image editing, effects, asset management, autosave/recovery, and release packaging. CI runs Flutter analysis and widget tests on pushes.

## Product principles

- Offline-first operation.
- Editable, non-destructive design objects.
- Responsive Android, iOS and Windows experiences.
- Original implementation and visual assets.
- No proprietary PixelLab code, logo or assets.
