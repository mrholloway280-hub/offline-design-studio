import 'dart:io';
import 'dart:typed_data';
Future<void> importFontDirectory(String path, Future<void> Function(String, Uint8List) onFont) async {
  final root = Directory(path);
  if (!await root.exists()) throw FileSystemException('The selected fonts folder does not exist.', path);
  var found = false;
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is! File || !RegExp(r'\.(ttf|otf)$', caseSensitive: false).hasMatch(entity.path)) continue;
    found = true;
    await onFont(entity.path.split(Platform.pathSeparator).last, await entity.readAsBytes());
  }
  if (!found) throw FileSystemException('No TTF or OTF fonts were found in the selected folder.', path);
}

Future<Uint8List> readFontFile(String path) async {
  return Uint8List.fromList(await File(path).readAsBytes());
}
