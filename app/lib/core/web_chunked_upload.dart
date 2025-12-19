// Web Chunked Upload Helper
// Uses JavaScript XMLHttpRequest for chunked file uploads on Flutter Web

import 'dart:typed_data';
import 'package:flutter/foundation.dart';

// Conditional import for web
import 'web_chunked_upload_stub.dart' if (dart.library.html) 'web_chunked_upload_impl.dart' as impl;

/// Upload file using chunked upload on web
/// Returns upload result on success
Future<Map<String, dynamic>?> webChunkedUpload({
  required Uint8List bytes,
  required String filename,
  required String apiUrl,
  required String apiKey,
  required String projectId,
  int chunkSize = 5 * 1024 * 1024, // 5MB default
  void Function(double progress, int uploaded, int total)? onProgress,
}) async {
  if (!kIsWeb) return null;
  
  return impl.chunkedUpload(
    bytes: bytes,
    filename: filename,
    apiUrl: apiUrl,
    apiKey: apiKey,
    projectId: projectId,
    chunkSize: chunkSize,
    onProgress: onProgress,
  );
}
