// Web implementation using dart:html
// ignore_for_file: avoid_web_libraries_in_flutter

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:html' as html;

Future<Map<String, dynamic>?> uploadFile({
  required Uint8List bytes,
  required String filename,
  required String apiUrl,
  required String apiKey,
  required String projectId,
  void Function(double progress)? onProgress,
}) async {
  final completer = Completer<Map<String, dynamic>?>();
  
  try {
    // Create form data
    final formData = html.FormData();
    
    // Create blob from bytes
    final blob = html.Blob([bytes]);
    
    // Append file
    formData.appendBlob('file', blob, filename);
    formData.append('project_id', projectId);
    
    // Create XMLHttpRequest
    final request = html.HttpRequest();
    request.open('POST', '$apiUrl/api/storage');
    
    // Set headers
    request.setRequestHeader('X-API-Key', apiKey);
    request.setRequestHeader('X-Project-ID', projectId);
    
    // Track progress
    request.upload.onProgress.listen((event) {
      if (event.lengthComputable && onProgress != null) {
        onProgress(event.loaded! / event.total!);
      }
    });
    
    // Handle completion
    request.onLoad.listen((event) {
      if (request.status == 200 || request.status == 201) {
        try {
          final response = json.decode(request.responseText ?? '{}');
          completer.complete(response as Map<String, dynamic>);
        } catch (e) {
          completer.complete({'status': 'ok', 'filename': filename});
        }
      } else {
        completer.completeError(
          Exception('Upload failed: ${request.status} - ${request.responseText}')
        );
      }
    });
    
    // Handle error
    request.onError.listen((event) {
      completer.completeError(Exception('Network error during upload'));
    });
    
    // Send
    request.send(formData);
    
  } catch (e) {
    completer.completeError(e);
  }
  
  return completer.future;
}
