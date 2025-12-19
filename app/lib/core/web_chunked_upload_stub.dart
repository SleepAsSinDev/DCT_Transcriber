// Stub for non-web platforms
import 'dart:typed_data';

Future<Map<String, dynamic>?> chunkedUpload({
  required Uint8List bytes,
  required String filename,
  required String apiUrl,
  required String apiKey,
  required String projectId,
  int chunkSize = 5 * 1024 * 1024,
  void Function(double progress, int uploaded, int total)? onProgress,
}) async {
  // Not implemented on non-web platforms
  return null;
}
