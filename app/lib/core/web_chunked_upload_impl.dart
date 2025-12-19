// Web implementation using dart:html for chunked upload
// ignore_for_file: avoid_web_libraries_in_flutter

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:html' as html;

Future<Map<String, dynamic>?> chunkedUpload({
  required Uint8List bytes,
  required String filename,
  required String apiUrl,
  required String apiKey,
  required String projectId,
  int chunkSize = 2 * 1024 * 1024, // 2MB - reduced from 5MB to avoid nginx 413 error
  void Function(double progress, int uploaded, int total)? onProgress,
}) async {
  try {
    // Step 1: Initialize upload session
    final initResult = await _initUpload(
      apiUrl: apiUrl,
      apiKey: apiKey,
      projectId: projectId,
      filename: filename,
      totalSize: bytes.length,
      chunkSize: chunkSize,
    );
    
    final sessionId = initResult['session_id'] as String;
    final totalChunks = initResult['total_chunks'] as int;
    
    // Step 2: Upload chunks
    for (int i = 0; i < totalChunks; i++) {
      final start = i * chunkSize;
      final end = (start + chunkSize > bytes.length) ? bytes.length : start + chunkSize;
      final chunkData = bytes.sublist(start, end);
      
      await _uploadChunk(
        apiUrl: apiUrl,
        apiKey: apiKey,
        sessionId: sessionId,
        chunkIndex: i,
        chunkData: Uint8List.fromList(chunkData),
      );
      
      onProgress?.call((i + 1) / totalChunks, i + 1, totalChunks);
    }
    
    // Step 3: Complete upload
    final result = await _completeUpload(
      apiUrl: apiUrl,
      apiKey: apiKey,
      sessionId: sessionId,
    );
    
    return result;
  } catch (e) {
    print('Web chunked upload error: $e');
    rethrow;
  }
}

Future<Map<String, dynamic>> _initUpload({
  required String apiUrl,
  required String apiKey,
  required String projectId,
  required String filename,
  required int totalSize,
  required int chunkSize,
}) async {
  final completer = Completer<Map<String, dynamic>>();
  
  final request = html.HttpRequest();
  request.open('POST', '$apiUrl/api/upload/init');
  request.setRequestHeader('Content-Type', 'application/json');
  request.setRequestHeader('X-API-Key', apiKey);
  request.setRequestHeader('X-Project-ID', projectId);
  
  request.onLoad.listen((event) {
    if (request.status == 200 || request.status == 201) {
      final response = json.decode(request.responseText ?? '{}');
      completer.complete(response as Map<String, dynamic>);
    } else {
      completer.completeError(Exception('Init upload failed: ${request.status} - ${request.responseText}'));
    }
  });
  
  request.onError.listen((event) {
    completer.completeError(Exception('Network error during init'));
  });
  
  request.send(json.encode({
    'filename': filename,
    'total_size': totalSize,
    'chunk_size': chunkSize,
    'project_id': projectId,
  }));
  
  return completer.future;
}

Future<void> _uploadChunk({
  required String apiUrl,
  required String apiKey,
  required String sessionId,
  required int chunkIndex,
  required Uint8List chunkData,
}) async {
  final completer = Completer<void>();
  
  final request = html.HttpRequest();
  request.open('POST', '$apiUrl/api/upload/$sessionId/chunk/$chunkIndex');
  request.setRequestHeader('Content-Type', 'application/octet-stream');
  request.setRequestHeader('X-API-Key', apiKey);
  // Set response type
  request.responseType = '';
  
  request.onLoad.listen((event) {
    if (request.status == 200 || request.status == 201) {
      completer.complete();
    } else {
      completer.completeError(Exception('Chunk upload failed: ${request.status} - ${request.responseText}'));
    }
  });
  
  request.onError.listen((event) {
    // Get more error details
    print('XHR Error - status: ${request.status}, statusText: ${request.statusText}');
    completer.completeError(Exception('Network error during chunk upload: ${request.statusText}'));
  });
  
  // Send raw bytes as Blob with explicit type
  final blob = html.Blob([chunkData.buffer], 'application/octet-stream');
  request.send(blob);
  
  return completer.future;
}

Future<Map<String, dynamic>> _completeUpload({
  required String apiUrl,
  required String apiKey,
  required String sessionId,
}) async {
  final completer = Completer<Map<String, dynamic>>();
  
  final request = html.HttpRequest();
  request.open('POST', '$apiUrl/api/upload/$sessionId/complete');
  request.setRequestHeader('Content-Type', 'application/json');
  request.setRequestHeader('X-API-Key', apiKey);
  
  request.onLoad.listen((event) {
    if (request.status == 200 || request.status == 201) {
      final response = json.decode(request.responseText ?? '{}');
      completer.complete(response as Map<String, dynamic>);
    } else {
      completer.completeError(Exception('Complete upload failed: ${request.status} - ${request.responseText}'));
    }
  });
  
  request.onError.listen((event) {
    completer.completeError(Exception('Network error during complete'));
  });
  
  request.send(json.encode({}));
  
  return completer.future;
}
