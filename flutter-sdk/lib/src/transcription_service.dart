import 'dart:typed_data';
import 'jam_client.dart';

/// Transcription service for audio/video transcription
/// 
/// Supports sync and async transcription with speaker diarization.
/// 
/// Example:
/// ```dart
/// final jam = Jam('https://api.jamteches.com');
/// await jam.auth.login(username: 'john', password: 'pass');
/// 
/// // Sync transcription
/// final result = await jam.transcription.transcribe(
///   '/path/to/audio.mp3',
///   projectId: 'my-project',
///   language: 'th',
///   diarize: true,
/// );
/// print(result['segments']);
/// 
/// // Async transcription for large files
/// final job = await jam.transcription.transcribeAsync(
///   '/path/to/video.mp4',
///   projectId: 'my-project',
/// );
/// 
/// // Check job status
/// final status = await jam.transcription.getJobStatus(job['job_id']);
/// ```
class TranscriptionService {
  final JamClient _client;

  TranscriptionService(this._client);

  // ==================== Sync Transcription ====================

  /// Transcribe audio/video file synchronously
  /// 
  /// For large files, use [transcribeAsync] instead.
  Future<Map<String, dynamic>> transcribe(
    String filePath, {
    String? projectId,
    String? language,
    bool diarize = false,
    String? subtitleFormat,
  }) async {
    final fields = <String, String>{};
    if (projectId != null) fields['project_id'] = projectId;
    if (language != null) fields['language'] = language;
    fields['diarize'] = diarize.toString();
    if (subtitleFormat != null) fields['subtitle_format'] = subtitleFormat;
    
    return await _client.postMultipart('/api/ai/transcribe', filePath, fields: fields);
  }

  // ==================== Async Transcription ====================

  /// Queue audio/video file for async transcription
  /// 
  /// Returns job ID for status tracking.
  Future<Map<String, dynamic>> transcribeAsync(
    String filePath, {
    required String projectId,
    String? language,
    bool diarize = false,
    String? subtitleFormat,
  }) async {
    final fields = <String, String>{
      'project_id': projectId,
    };
    if (language != null) fields['language'] = language;
    fields['diarize'] = diarize.toString();
    if (subtitleFormat != null) fields['subtitle_format'] = subtitleFormat;
    
    return await _client.postMultipart('/api/ai/transcribe-async', filePath, fields: fields);
  }

  /// Queue audio/video bytes for async transcription (for Flutter Web)
  /// 
  /// Use this method when you have file bytes instead of a file path.
  /// Returns job ID for status tracking.
  Future<Map<String, dynamic>> transcribeAsyncFromBytes(
    Uint8List bytes,
    String filename, {
    required String projectId,
    String? language,
    bool diarize = false,
    String? subtitleFormat,
    String? meetingId,
  }) async {
    final fields = <String, String>{
      'project_id': projectId,
    };
    if (language != null) fields['language'] = language;
    fields['diarize'] = diarize.toString();
    if (subtitleFormat != null) fields['subtitle_format'] = subtitleFormat;
    if (meetingId != null) fields['meeting_id'] = meetingId;
    
    return await _client.postMultipartBytes(
      '/api/ai/transcribe-async',
      bytes,
      filename,
      fields: fields,
    );
  }

  // ==================== Job Queue ====================

  /// Get transcription job status
  Future<Map<String, dynamic>> getJobStatus(String jobId) async {
    return await _client.get('/api/jobs/$jobId');
  }

  /// List all transcription jobs
  Future<Map<String, dynamic>> listJobs({
    String? projectId,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'limit': limit.toString(),
    };
    if (projectId != null) params['project_id'] = projectId;
    
    return await _client.get('/api/jobs', queryParams: params);
  }

  /// Delete a transcription job
  Future<Map<String, dynamic>> deleteJob(String jobId) async {
    return await _client.delete('/api/jobs/$jobId');
  }

  // ==================== Transcription Records ====================

  /// Create a transcription record
  Future<Map<String, dynamic>> create({
    required String projectId,
    required String filename,
    required String language,
    required double duration,
    required List<TranscriptSegment> segments,
    String? subtitle,
    String? subtitleFormat,
    bool diarizationEnabled = false,
    List<String>? speakers,
    bool isVideo = false,
  }) async {
    return await _client.post('/api/transcriptions', body: {
      'project_id': projectId,
      'filename': filename,
      'language': language,
      'duration': duration,
      'segments': segments.map((s) => s.toJson()).toList(),
      if (subtitle != null) 'subtitle': subtitle,
      if (subtitleFormat != null) 'subtitle_format': subtitleFormat,
      'diarization_enabled': diarizationEnabled,
      if (speakers != null) 'speakers': speakers,
      'is_video': isVideo,
    });
  }

  /// List transcriptions
  Future<Map<String, dynamic>> list({
    String? projectId,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (projectId != null) params['project_id'] = projectId;
    
    return await _client.get('/api/transcriptions', queryParams: params);
  }

  /// Get a transcription by ID
  Future<Map<String, dynamic>> get(String id) async {
    return await _client.get('/api/transcriptions/$id');
  }

  /// Delete a transcription
  Future<Map<String, dynamic>> delete(String id) async {
    return await _client.delete('/api/transcriptions/$id');
  }

  /// Update speaker names in a transcription
  /// 
  /// Takes a map of speaker IDs to new names, e.g.:
  /// ```dart
  /// {'SPEAKER_00': 'John', 'SPEAKER_01': 'Jane'}
  /// ```
  Future<Map<String, dynamic>> updateSpeakers(
    String id,
    Map<String, String> speakerMapping,
  ) async {
    return await _client.patch(
      '/api/transcriptions/$id/speakers',
      body: {'speaker_mapping': speakerMapping},
    );
  }

  /// Search transcriptions
  Future<List<dynamic>> search({
    String? query,
    String? language,
    String? projectId,
  }) async {
    final params = <String, String>{};
    if (query != null) params['q'] = query;
    if (language != null) params['language'] = language;
    if (projectId != null) params['project_id'] = projectId;
    
    final response = await _client.get('/api/transcriptions/search', queryParams: params);
    if (response is List) return response;
    return response['data'] ?? [];
  }
}

/// Transcript segment model
class TranscriptSegment {
  final double start;
  final double end;
  final String text;
  final String? speaker;

  TranscriptSegment({
    required this.start,
    required this.end,
    required this.text,
    this.speaker,
  });

  Map<String, dynamic> toJson() => {
    'start': start,
    'end': end,
    'text': text,
    if (speaker != null) 'speaker': speaker,
  };

  factory TranscriptSegment.fromJson(Map<String, dynamic> json) {
    return TranscriptSegment(
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
      text: json['text'] as String,
      speaker: json['speaker'] as String?,
    );
  }
}
