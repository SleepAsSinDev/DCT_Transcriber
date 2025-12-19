// Web Upload Helper
// Uses JavaScript Fetch API for file uploads (bypasses Flutter http limitations)

import 'dart:typed_data';
import 'package:flutter/foundation.dart';

// Conditional import for web
import 'web_upload_stub.dart' if (dart.library.html) 'web_upload_impl.dart' as impl;

/// Upload file using platform-specific method
/// On web: uses JavaScript Fetch API
/// On other platforms: returns null (use SDK)
Future<Map<String, dynamic>?> uploadFileWeb({
  required Uint8List bytes,
  required String filename,
  required String apiUrl,
  required String apiKey,
  required String projectId,
  void Function(double progress)? onProgress,
}) async {
  if (!kIsWeb) return null;
  
  return impl.uploadFile(
    bytes: bytes,
    filename: filename,
    apiUrl: apiUrl,
    apiKey: apiKey,
    projectId: projectId,
    onProgress: onProgress,
  );
}
