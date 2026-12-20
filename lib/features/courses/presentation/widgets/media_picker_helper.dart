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
  final file = await FilePicker.pickFile(type: type);
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  return PickedMediaFile(name: file.name, bytes: bytes);
}
