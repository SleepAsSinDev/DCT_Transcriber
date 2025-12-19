import 'package:jam_server_sdk/jam.dart';
import 'package:path/path.dart' as path;
import 'jam_service.dart';
import '../core/config.dart';

/// Transcription Service
/// 
/// Handles audio/video transcription with speaker diarization

class TranscriptionService {
  final JamService _jamService = JamService.instance;
  
  Jam get _jam => _jamService.jam;
  String get _projectId => _jamService.projectId ?? '';
  
  /// Transcribe a file (sync - for small files)
  Future<Map<String, dynamic>> transcribe({
    required String filePath,
    String? language,
    bool diarize = true,
    String? subtitleFormat,
  }) async {
    // Check if file needs conversion to WAV
    final extension = path.extension(filePath).replaceFirst('.', '').toLowerCase();
    String fileToTranscribe = filePath;
    
    if (!['wav', 'mp3'].contains(extension)) {
      // Convert to WAV using MediaService
      final convertResult = await _convertToWav(filePath);
      fileToTranscribe = convertResult['output_path'] ?? filePath;
    }
    
    return await _jam.transcription.transcribe(
      fileToTranscribe,
      projectId: _projectId,
      language: language ?? AppConfig.defaultLanguage,
      diarize: diarize,
      subtitleFormat: subtitleFormat,
    );
  }
  
  /// Transcribe a file (async - for large files)
  Future<Map<String, dynamic>> transcribeAsync({
    required String filePath,
    String? language,
    bool diarize = true,
    String? subtitleFormat,
  }) async {
    // Check if file needs conversion to WAV
    final extension = path.extension(filePath).replaceFirst('.', '').toLowerCase();
    String fileToTranscribe = filePath;
    
    if (!['wav', 'mp3'].contains(extension)) {
      // Convert to WAV using MediaService
      final convertResult = await _convertToWav(filePath);
      fileToTranscribe = convertResult['output_path'] ?? filePath;
    }
    
    return await _jam.transcription.transcribeAsync(
      fileToTranscribe,
      projectId: _projectId,
      language: language ?? AppConfig.defaultLanguage,
      diarize: diarize,
      subtitleFormat: subtitleFormat,
    );
  }
  
  /// Convert video/audio to WAV
  Future<Map<String, dynamic>> _convertToWav(String filePath) async {
    final extension = path.extension(filePath).replaceFirst('.', '').toLowerCase();
    
    // Check if it's a video file
    if (AppConfig.videoExtensions.contains(extension)) {
      // Extract audio from video and convert to WAV
      return await _jam.media.extractAudio(
        filePath,
        audioFormat: 'wav',
        bitrate: '192k',
      );
    } else {
      // Convert audio to WAV
      return await _jam.media.convertAudio(
        filePath,
        outputFormat: 'wav',
        sampleRate: 16000,  // 16kHz for better transcription
      );
    }
  }
  
  /// Get job status
  Future<Map<String, dynamic>> getJobStatus(String jobId) async {
    return await _jam.transcription.getJobStatus(jobId);
  }
  
  /// List transcription jobs
  Future<List<dynamic>> listJobs({int limit = 20}) async {
    final result = await _jam.transcription.listJobs(
      projectId: _projectId,
      limit: limit,
    );
    return result['jobs'] as List? ?? [];
  }
  
  /// Delete a job
  Future<void> deleteJob(String jobId) async {
    await _jam.transcription.deleteJob(jobId);
  }
  
  /// Save transcription result
  Future<Map<String, dynamic>> saveTranscription({
    required String meetingId,
    required String filename,
    required String language,
    required double duration,
    required List<Map<String, dynamic>> segments,
    String? subtitle,
    String? subtitleFormat,
    bool diarizationEnabled = true,
    List<String>? speakers,
    Map<String, String>? speakerNames,
    bool isVideo = false,
  }) async {
    final data = {
      'meeting_id': meetingId,
      'filename': filename,
      'language': language,
      'duration': duration,
      'segments': segments,
      'subtitle': subtitle,
      'subtitle_format': subtitleFormat,
      'diarization_enabled': diarizationEnabled,
      'speakers': speakers ?? [],
      'speaker_names': speakerNames ?? {},
      'is_video': isVideo,
      'created_at': DateTime.now().toIso8601String(),
    };
    
    _jam.setProject(_projectId);
    return await _jam.db.collection('transcriptions').add(data);
  }
  
  /// Get transcription by meeting ID
  Future<Map<String, dynamic>?> getByMeeting(String meetingId) async {
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('transcriptions').list(
      filters: {'meeting_id': meetingId},
      limit: 1,
    );
    
    final data = result['data'] as List? ?? [];
    return data.isNotEmpty ? data.first : null;
  }
  
  /// Get all transcriptions
  Future<List<Map<String, dynamic>>> getAll({
    int page = 1,
    int limit = 20,
  }) async {
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('transcriptions').list(
      page: page,
      limit: limit,
      sort: 'created_at:desc',
    );
    
    return (result['data'] as List? ?? []).cast<Map<String, dynamic>>();
  }
  
  /// Update speaker names
  Future<void> updateSpeakerNames(
    String transcriptionId,
    Map<String, String> speakerNames,
  ) async {
    _jam.setProject(_projectId);
    await _jam.db.collection('transcriptions').update(transcriptionId, {
      'speaker_names': speakerNames,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
  
  /// Search transcriptions
  Future<List<Map<String, dynamic>>> search({
    required String query,
    String? language,
  }) async {
    final results = await _jam.transcription.search(
      query: query,
      language: language,
      projectId: _projectId,
    );
    return results.cast<Map<String, dynamic>>();
  }
  
  /// Delete transcription
  Future<void> delete(String id) async {
    _jam.setProject(_projectId);
    await _jam.db.collection('transcriptions').delete(id);
  }
  
  /// Get transcription statistics
  Future<Map<String, dynamic>> getStats() async {
    final transcriptions = await getAll(limit: 1000);
    
    double totalDuration = 0;
    int totalSegments = 0;
    Set<String> allSpeakers = {};
    Map<String, int> languageCount = {};
    
    for (final trans in transcriptions) {
      totalDuration += (trans['duration'] as num?)?.toDouble() ?? 0;
      totalSegments += (trans['segments'] as List?)?.length ?? 0;
      
      final speakers = trans['speakers'] as List? ?? [];
      allSpeakers.addAll(speakers.cast<String>());
      
      final lang = trans['language'] as String? ?? 'unknown';
      languageCount[lang] = (languageCount[lang] ?? 0) + 1;
    }
    
    return {
      'total_transcriptions': transcriptions.length,
      'total_duration_hours': totalDuration / 3600,
      'total_segments': totalSegments,
      'unique_speakers': allSpeakers.length,
      'by_language': languageCount,
    };
  }
}
