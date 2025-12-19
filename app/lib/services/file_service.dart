import 'dart:io';
import 'dart:typed_data';
import 'package:jam_server_sdk/jam.dart';
import 'package:path/path.dart' as path;
import 'jam_service.dart';
import '../core/config.dart';
import '../features/files/models/attachment.dart';

/// File Service
/// 
/// Handles file upload, download, and management

class FileService {
  final JamService _jamService = JamService.instance;
  
  Jam get _jam => _jamService.jam;
  String get _projectId => _jamService.projectId ?? '';
  
  /// Upload a file
  Future<Attachment> uploadFile({
    required String filePath,
    required String meetingId,
    String? description,
    void Function(double progress)? onProgress,
  }) async {
    final file = File(filePath);
    final filename = path.basename(filePath);
    final extension = path.extension(filePath).replaceFirst('.', '').toLowerCase();
    final fileSize = await file.length();
    final category = AppConfig.getFileCategory(extension);
    
    // Use chunked upload for large files (>10MB)
    Map<String, dynamic> uploadResult;
    
    if (fileSize > 10 * 1024 * 1024) {
      // Chunked upload
      uploadResult = await _jam.chunkedUpload.upload(
        filePath,
        projectId: _projectId,
        onProgress: (progress, uploaded, total) {
          onProgress?.call(progress);
        },
      );
    } else {
      // Regular upload
      uploadResult = await _jam.storage.upload(filePath, projectId: _projectId);
    }
    
    // Save metadata to database
    final metadata = {
      'meeting_id': meetingId,
      'filename': uploadResult['filename'] ?? filename,
      'original_name': filename,
      'file_type': category,
      'extension': extension,
      'mime_type': uploadResult['mime_type'] ?? _getMimeType(extension),
      'size': fileSize,
      'url': uploadResult['url'] ?? '',
      'description': description ?? '',
      'created_at': DateTime.now().toIso8601String(),
    };
    
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('attachments').add(metadata);
    return Attachment.fromJson(result);
  }
  
  /// Upload bytes
  Future<Attachment> uploadBytes({
    required Uint8List bytes,
    required String filename,
    required String meetingId,
    String? description,
  }) async {
    final extension = path.extension(filename).replaceFirst('.', '').toLowerCase();
    final category = AppConfig.getFileCategory(extension);
    
    final uploadResult = await _jam.storage.uploadBytes(
      bytes,
      filename,
      projectId: _projectId,
    );
    
    final metadata = {
      'meeting_id': meetingId,
      'filename': uploadResult['filename'] ?? filename,
      'original_name': filename,
      'file_type': category,
      'extension': extension,
      'mime_type': uploadResult['mime_type'] ?? _getMimeType(extension),
      'size': bytes.length,
      'url': uploadResult['url'] ?? '',
      'description': description ?? '',
      'created_at': DateTime.now().toIso8601String(),
    };
    
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('attachments').add(metadata);
    return Attachment.fromJson(result);
  }
  
  /// Get all attachments
  Future<List<Attachment>> getAll({
    String? meetingId,
    String? fileType,
    int page = 1,
    int limit = 50,
  }) async {
    final filters = <String, dynamic>{};
    if (meetingId != null) filters['meeting_id'] = meetingId;
    if (fileType != null) filters['file_type'] = fileType;
    
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('attachments').list(
      page: page,
      limit: limit,
      sort: 'created_at:desc',
      filters: filters.isNotEmpty ? filters : null,
    );
    
    final data = result['data'] as List? ?? [];
    return data.map((e) => Attachment.fromJson(e)).toList();
  }
  
  /// Get attachments by meeting
  Future<List<Attachment>> getByMeeting(String meetingId) async {
    return await getAll(meetingId: meetingId);
  }
  
  /// Get attachments by type
  Future<List<Attachment>> getByType(String fileType) async {
    return await getAll(fileType: fileType);
  }
  
  /// Get attachments grouped by date
  Future<Map<String, List<Attachment>>> getGroupedByDate() async {
    final attachments = await getAll(limit: 500);
    
    final grouped = <String, List<Attachment>>{};
    for (final attachment in attachments) {
      final dateKey = _formatDateKey(attachment.createdAt);
      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(attachment);
    }
    
    return grouped;
  }
  
  /// Get attachments grouped by meeting
  Future<Map<String, List<Attachment>>> getGroupedByMeeting() async {
    final attachments = await getAll(limit: 500);
    
    final grouped = <String, List<Attachment>>{};
    for (final attachment in attachments) {
      final meetingId = attachment.meetingId;
      grouped.putIfAbsent(meetingId, () => []);
      grouped[meetingId]!.add(attachment);
    }
    
    return grouped;
  }
  
  /// Get attachments grouped by type
  Future<Map<String, List<Attachment>>> getGroupedByType() async {
    final attachments = await getAll(limit: 500);
    
    final grouped = <String, List<Attachment>>{};
    for (final attachment in attachments) {
      final type = attachment.fileType;
      grouped.putIfAbsent(type, () => []);
      grouped[type]!.add(attachment);
    }
    
    return grouped;
  }
  
  /// Get attachment by ID
  Future<Attachment> getById(String id) async {
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('attachments').get(id);
    return Attachment.fromJson(result);
  }
  
  /// Download file as bytes
  Future<Uint8List> downloadBytes(String filename) async {
    return await _jam.storage.downloadBytes(_projectId, filename);
  }
  
  /// Get download URL
  String getDownloadUrl(String filename) {
    return _jam.storage.getDownloadUrl(_projectId, filename);
  }
  
  /// Delete attachment
  Future<void> delete(String id) async {
    final attachment = await getById(id);
    
    // Delete from storage
    await _jam.storage.delete(attachment.filename);
    
    // Delete metadata from database
    _jam.setProject(_projectId);
    await _jam.db.collection('attachments').delete(id);
  }
  
  /// Get file statistics
  Future<Map<String, dynamic>> getStats() async {
    final attachments = await getAll(limit: 1000);
    
    int totalSize = 0;
    Map<String, int> typeCount = {};
    
    for (final attachment in attachments) {
      totalSize += attachment.size;
      typeCount[attachment.fileType] = (typeCount[attachment.fileType] ?? 0) + 1;
    }
    
    return {
      'total_files': attachments.length,
      'total_size_bytes': totalSize,
      'total_size_mb': totalSize / (1024 * 1024),
      'by_type': typeCount,
    };
  }
  
  String _formatDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
  
  String _getMimeType(String extension) {
    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'mp3': 'audio/mpeg',
      'wav': 'audio/wav',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
    };
    return mimeTypes[extension] ?? 'application/octet-stream';
  }
}
