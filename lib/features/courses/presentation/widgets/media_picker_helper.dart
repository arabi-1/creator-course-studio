import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Selected local file payload ready for Supabase Storage upload.
class PickedMediaFile {
  const PickedMediaFile({
    required this.name,
    required this.bytes,
  });

  final String name;
  final Uint8List bytes;
}

/// Picks an image or video file using `file_picker` and returns its bytes.
Future<PickedMediaFile?> pickMediaFile({required FileType type}) async {
  final result = await FilePicker.platform.pickFiles(
    type: type,
    withData: true,
  );

  if (result == null || result.files.isEmpty) return null;

  final file = result.files.single;
  Uint8List? bytes = file.bytes;
  if (bytes == null && file.path != null) {
    bytes = await File(file.path!).readAsBytes();
  }
  if (bytes == null) return null;

  return PickedMediaFile(name: file.name, bytes: bytes);
}
