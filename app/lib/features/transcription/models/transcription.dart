/// Transcription Segment Model
/// 
/// Represents a segment of transcribed text with speaker info

class TranscriptionSegment {
  final double start;
  final double end;
  final String text;
  final String? speaker;
  
  TranscriptionSegment({
    required this.start,
    required this.end,
    required this.text,
    this.speaker,
  });
  
  factory TranscriptionSegment.fromJson(Map<String, dynamic> json) {
    return TranscriptionSegment(
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
      text: json['text'] ?? '',
      speaker: json['speaker'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'start': start,
      'end': end,
      'text': text,
      'speaker': speaker,
    };
  }
  
  double get duration => end - start;
  
  String get startFormatted => _formatTime(start);
  String get endFormatted => _formatTime(end);
  String get timeRange => '$startFormatted - $endFormatted';
  
  String _formatTime(double seconds) {
    final mins = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

/// Full Transcription Model
class Transcription {
  final String id;
  final String meetingId;
  final String filename;
  final String language;
  final double duration;
  final List<TranscriptionSegment> segments;
  final String? subtitle;
  final String? subtitleFormat;
  final bool diarizationEnabled;
  final List<String> speakers;
  final Map<String, String> speakerNames;
  final bool isVideo;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  Transcription({
    required this.id,
    required this.meetingId,
    required this.filename,
    required this.language,
    required this.duration,
    required this.segments,
    this.subtitle,
    this.subtitleFormat,
    this.diarizationEnabled = true,
    this.speakers = const [],
    this.speakerNames = const {},
    this.isVideo = false,
    required this.createdAt,
    this.updatedAt,
  });
  
  factory Transcription.fromJson(Map<String, dynamic> json) {
    return Transcription(
      id: json['id'] ?? '',
      meetingId: json['meeting_id'] ?? '',
      filename: json['filename'] ?? '',
      language: json['language'] ?? 'th',
      duration: (json['duration'] as num?)?.toDouble() ?? 0,
      segments: (json['segments'] as List?)
          ?.map((e) => TranscriptionSegment.fromJson(e))
          .toList() ?? [],
      subtitle: json['subtitle'],
      subtitleFormat: json['subtitle_format'],
      diarizationEnabled: json['diarization_enabled'] ?? true,
      speakers: (json['speakers'] as List?)?.cast<String>() ?? [],
      speakerNames: (json['speaker_names'] as Map?)?.cast<String, String>() ?? {},
      isVideo: json['is_video'] ?? false,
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
      'meeting_id': meetingId,
      'filename': filename,
      'language': language,
      'duration': duration,
      'segments': segments.map((s) => s.toJson()).toList(),
      'subtitle': subtitle,
      'subtitle_format': subtitleFormat,
      'diarization_enabled': diarizationEnabled,
      'speakers': speakers,
      'speaker_names': speakerNames,
      'is_video': isVideo,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
  
  /// Get full text
  String get fullText => segments.map((s) => s.text).join(' ');
  
  /// Get text by speaker
  Map<String, List<TranscriptionSegment>> get segmentsBySpeaker {
    final map = <String, List<TranscriptionSegment>>{};
    for (final segment in segments) {
      final speaker = segment.speaker ?? 'Unknown';
      map.putIfAbsent(speaker, () => []);
      map[speaker]!.add(segment);
    }
    return map;
  }
  
  /// Get speaker display name
  String getSpeakerName(String speakerId) {
    return speakerNames[speakerId] ?? speakerId.replaceAll('SPEAKER_', 'ผู้พูด ');
  }
  
  /// Duration formatted
  String get durationFormatted {
    final mins = (duration / 60).floor();
    final secs = (duration % 60).floor();
    if (mins >= 60) {
      final hours = (mins / 60).floor();
      final m = mins % 60;
      return '${hours}h ${m}m ${secs}s';
    }
    return '${mins}m ${secs}s';
  }
  
  /// Word count
  int get wordCount => fullText.split(RegExp(r'\s+')).length;
  
  /// Language display
  String get languageText {
    switch (language) {
      case 'th':
        return 'ไทย';
      case 'en':
        return 'English';
      case 'ja':
        return '日本語';
      case 'zh':
        return '中文';
      default:
        return language;
    }
  }
}
