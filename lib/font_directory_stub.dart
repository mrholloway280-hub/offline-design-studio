import 'dart:typed_data';
Future<void> importFontDirectory(String path, Future<void> Function(String, Uint8List) onFont) async {
  throw UnsupportedError('Folder import is not supported on this platform. Use a ZIP archive.');
}

Future<Uint8List> readFontFile(String path) async {
  throw UnsupportedError('Reading a local file path is not supported on this platform.');
}
