/// Meeting Model
/// 
/// Represents a meeting with transcription

class Meeting {
  final String id;
  final String title;
  final String description;
  final List<String> participants;
  final String status; // draft, recording, transcribing, completed
  final DateTime? scheduledDate;
  final double? duration; // in seconds
  final String? audioFile;
  final String? transcriptionId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  Meeting({
    required this.id,
    required this.title,
    this.description = '',
    this.participants = const [],
    this.status = 'draft',
    this.scheduledDate,
    this.duration,
    this.audioFile,
    this.transcriptionId,
    required this.createdAt,
    this.updatedAt,
  });
  
  factory Meeting.fromJson(Map<String, dynamic> json) {
    return Meeting(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      participants: (json['participants'] as List?)?.cast<String>() ?? [],
      status: json['status'] ?? 'draft',
      scheduledDate: json['scheduled_date'] != null 
          ? DateTime.tryParse(json['scheduled_date']) 
          : null,
      duration: (json['duration'] as num?)?.toDouble(),
      audioFile: json['audio_file'],
      transcriptionId: json['transcription_id'],
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      updatedAt: json['updated_at'] != null 
          ? DateTime.tryParse(json['updated_at']) 
          : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'participants': participants,
      'status': status,
      'scheduled_date': scheduledDate?.toIso8601String(),
      'duration': duration,
      'audio_file': audioFile,
      'transcription_id': transcriptionId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
  
  Meeting copyWith({
    String? id,
    String? title,
    String? description,
    List<String>? participants,
    String? status,
    DateTime? scheduledDate,
    double? duration,
    String? audioFile,
    String? transcriptionId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Meeting(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      participants: participants ?? this.participants,
      status: status ?? this.status,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      duration: duration ?? this.duration,
      audioFile: audioFile ?? this.audioFile,
      transcriptionId: transcriptionId ?? this.transcriptionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
  
  // Helpers
  bool get isDraft => status == 'draft';
  bool get isRecording => status == 'recording';
  bool get isTranscribing => status == 'transcribing';
  bool get isCompleted => status == 'completed';
  
  String get statusText {
    switch (status) {
      case 'draft':
        return 'ร่าง';
      case 'recording':
        return 'กำลังบันทึก';
      case 'transcribing':
        return 'กำลังถอดเสียง';
      case 'completed':
        return 'เสร็จสิ้น';
      default:
        return status;
    }
  }
  
  String get durationFormatted {
    if (duration == null) return '--:--';
    final minutes = (duration! / 60).floor();
    final seconds = (duration! % 60).floor();
    if (minutes >= 60) {
      final hours = (minutes / 60).floor();
      final mins = minutes % 60;
      return '${hours}h ${mins}m';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  String get participantCount => '${participants.length} คน';
}
