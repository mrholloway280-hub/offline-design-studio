import 'dart:typed_data';

Future<void> importFontDirectory(
  String path,
  Future<void> Function(String filename, Uint8List bytes) onFont,
) async {
  throw UnsupportedError('Folder import is not supported on this platform. Use a ZIP archive.');
}
