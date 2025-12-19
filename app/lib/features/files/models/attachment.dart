/// Attachment Model
/// 
/// Represents a file attached to a meeting

class Attachment {
  final String id;
  final String meetingId;
  final String filename;
  final String originalName;
  final String fileType; // image, document, video, audio, other
  final String extension;
  final String mimeType;
  final int size; // bytes
  final String url;
  final String? thumbnailUrl;
  final String description;
  final DateTime createdAt;
  
  Attachment({
    required this.id,
    required this.meetingId,
    required this.filename,
    required this.originalName,
    required this.fileType,
    required this.extension,
    required this.mimeType,
    required this.size,
    required this.url,
    this.thumbnailUrl,
    this.description = '',
    required this.createdAt,
  });
  
  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      id: json['id'] ?? '',
      meetingId: json['meeting_id'] ?? '',
      filename: json['filename'] ?? '',
      originalName: json['original_name'] ?? json['filename'] ?? '',
      fileType: json['file_type'] ?? 'other',
      extension: json['extension'] ?? '',
      mimeType: json['mime_type'] ?? '',
      size: json['size'] ?? 0,
      url: json['url'] ?? '',
      thumbnailUrl: json['thumbnail_url'],
      description: json['description'] ?? '',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'meeting_id': meetingId,
      'filename': filename,
      'original_name': originalName,
      'file_type': fileType,
      'extension': extension,
      'mime_type': mimeType,
      'size': size,
      'url': url,
      'thumbnail_url': thumbnailUrl,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }
  
  // Helpers
  bool get isImage => fileType == 'image';
  bool get isDocument => fileType == 'document';
  bool get isVideo => fileType == 'video';
  bool get isAudio => fileType == 'audio';
  
  String get sizeFormatted {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  
  String get dateFormatted {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    
    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return '${diff.inMinutes} นาทีที่แล้ว';
      }
      return '${diff.inHours} ชั่วโมงที่แล้ว';
    }
    if (diff.inDays == 1) return 'เมื่อวาน';
    if (diff.inDays < 7) return '${diff.inDays} วันที่แล้ว';
    
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
  
  String get fileTypeText {
    switch (fileType) {
      case 'image':
        return 'รูปภาพ';
      case 'document':
        return 'เอกสาร';
      case 'video':
        return 'วิดีโอ';
      case 'audio':
        return 'เสียง';
      default:
        return 'อื่นๆ';
    }
  }
  
  String get icon {
    switch (fileType) {
      case 'image':
        return '🖼️';
      case 'document':
        if (extension == 'pdf') return '📕';
        if (['doc', 'docx'].contains(extension)) return '📘';
        if (['xls', 'xlsx'].contains(extension)) return '📗';
        if (['ppt', 'pptx'].contains(extension)) return '📙';
        return '📄';
      case 'video':
        return '🎬';
      case 'audio':
        return '🎵';
      default:
        return '📁';
    }
  }
}
