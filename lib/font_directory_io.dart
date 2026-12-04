import 'dart:io';
import 'dart:typed_data';

Future<void> importFontDirectory(
  String path,
  Future<void> Function(String filename, Uint8List bytes) onFont,
) async {
  final root = Directory(path);
  if (!await root.exists()) {
    throw FileSystemException('The selected fonts folder does not exist.', path);
  }
  var found = false;
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is! File ||
        !RegExp(r'\.(ttf|otf), caseSensitive: false).hasMatch(entity.path)) {
      continue;
    }
    found = true;
    final bytes = await entity.readAsBytes();
    await onFont(entity.uri.pathSegments.isEmpty
        ? entity.path.split(Platform.pathSeparator).last
        : entity.uri.pathSegments.last, bytes);
  }
  if (!found) {
    throw FileSystemException('No TTF or OTF fonts were found in the selected folder.', path);
  }
}
, caseSensitive: false).hasMatch(entity.path)) {
      continue;
    }
    found = true;
    final bytes = await entity.readAsBytes();
    await onFont(entity.uri.pathSegments.isEmpty
        ? entity.path.split(Platform.pathSeparator).last
        : entity.uri.pathSegments.last, bytes);
  }
  if (!found) {
    throw FileSystemException('No TTF or OTF fonts were found in the selected folder.', path);
  }
}
