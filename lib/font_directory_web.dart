import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

Future<void> importFontDirectory(
  String ignoredPath,
  Future<void> Function(String, Uint8List) onFont,
) async {
  final input = html.FileUploadInputElement()
    ..multiple = true
    ..accept = '.ttf,.otf'
    ..attributes['webkitdirectory'] = ''
    ..style.display = 'none';
  html.document.body?.append(input);
  try {
    // Trigger immediately while still inside the user's tap interaction.
    input.click();
    await input.onChange.first;
    final files = input.files;
    if (files == null || files.isEmpty) {
      throw StateError('The selected folder contains no readable files.');
    }
    var found = 0;
    for (final file in files) {
      if (!RegExp(r'\\.(ttf|otf)$', caseSensitive: false).hasMatch(file.name)) {
        continue;
      }
      found++;
      final reader = html.FileReader();
      final completed = reader.onLoad.first;
      reader.readAsArrayBuffer(file);
      await completed;
      final result = reader.result;
      if (result is ByteBuffer) {
        await onFont(file.name, Uint8List.view(result));
      } else if (result is Uint8List) {
        await onFont(file.name, result);
      } else {
        await onFont(file.name, Uint8List(0));
      }
    }
    if (found == 0) {
      throw StateError('No TTF or OTF font files were found in that folder.');
    }
  } finally {
    input.remove();
  }
}

Future<Uint8List> readFontFile(String path) async =>
    throw UnsupportedError('Local file paths are unavailable in the browser.');
