// Stub for non-web platforms
import 'dart:typed_data';

Future<Map<String, dynamic>?> uploadFile({
  required Uint8List bytes,
  required String filename,
  required String apiUrl,
  required String apiKey,
  required String projectId,
  void Function(double progress)? onProgress,
}) async {
  // Not implemented on non-web platforms
  return null;
}
