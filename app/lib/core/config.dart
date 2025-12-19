/// Application Configuration
/// 
/// Contains all app-wide configuration constants

class AppConfig {
  // API Configuration
  // static const String apiBaseUrl = 'https://api.jamteches.com';
  static const String apiBaseUrl = 'http://localhost:8000'; // Temporary for local testing
  
  // API Key for Jam Server (used internally for SDK initialization)
  static const String apiKey = 'jam_pk_f65857071f39772fa901988d4aca488ecb87d7a24c415384de97d891c48b4204';
  
  // Default Project ID for DCT Transcriber
  static const String defaultProjectId = '6940f0fddbd4854b47bd654e';
  
  // App Info
  static const String appName = 'DCT Transcriber';
  static const String appVersion = '1.0.0';
  
  // Current Project ID (will be set after login)
  static String? projectId;
  
  // Supported file types for transcription
  static const List<String> audioExtensions = [
    'mp3', 'wav', 'aac', 'm4a', 'ogg', 'flac', 'wma'
  ];
  
  static const List<String> videoExtensions = [
    'mp4', 'mov', 'avi', 'mkv', 'webm', 'wmv', 'flv'
  ];
  
  // All supported media for transcription
  static List<String> get transcribableExtensions => 
    [...audioExtensions, ...videoExtensions];
  
  // Document types
  static const List<String> documentExtensions = [
    'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'rtf'
  ];
  
  static const List<String> imageExtensions = [
    'jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'svg'
  ];
  
  // Transcription settings
  static const String defaultLanguage = 'th';
  static const bool defaultDiarization = true;
  
  // Chunk upload settings
  static const int chunkSizeBytes = 5 * 1024 * 1024; // 5MB
  
  // Cache settings
  static const Duration cacheDuration = Duration(hours: 24);
  
  // File categories
  static String getFileCategory(String extension) {
    final ext = extension.toLowerCase();
    if (audioExtensions.contains(ext)) return 'audio';
    if (videoExtensions.contains(ext)) return 'video';
    if (documentExtensions.contains(ext)) return 'document';
    if (imageExtensions.contains(ext)) return 'image';
    return 'other';
  }
  
  // Check if file can be transcribed
  static bool canTranscribe(String extension) {
    return transcribableExtensions.contains(extension.toLowerCase());
  }
}
