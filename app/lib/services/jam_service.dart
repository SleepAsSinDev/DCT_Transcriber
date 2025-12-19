import 'package:jam_server_sdk/jam.dart';
import '../core/config.dart';

/// Jam Service Wrapper
/// 
/// Singleton wrapper for Jam SDK with convenience methods
/// Uses API key from config for all operations

class JamService {
  static JamService? _instance;
  late Jam _jam;
  
  JamService._() {
    // Initialize with API key from config
    _jam = Jam(
      AppConfig.apiBaseUrl,
      apiKey: AppConfig.apiKey,
    );
  }
  
  static JamService get instance {
    _instance ??= JamService._();
    return _instance!;
  }
  
  /// Initialize for project user login
  Future<ProjectAuthResponse> initProjectUser({
    required String email,
    required String password,
    String? projectId,
  }) async {
    final effectiveProjectId = projectId ?? AppConfig.defaultProjectId;
    
    _jam.setProject(effectiveProjectId);
    AppConfig.projectId = effectiveProjectId;
    
    final auth = _jam.projectAuth(effectiveProjectId);
    final result = await auth.login(email: email, password: password);
    return result;
  }
  
  /// Register project user
  Future<ProjectAuthResponse> registerProjectUser({
    required String email,
    required String password,
    String? username,
    String? projectId,
  }) async {
    final effectiveProjectId = projectId ?? AppConfig.defaultProjectId;
    
    final auth = _jam.projectAuth(effectiveProjectId);
    return await auth.register(
      email: email,
      password: password,
      username: username,
    );
  }
  
  /// Get Jam instance
  Jam get jam => _jam;
  
  /// Get current project ID
  String? get projectId => _jam.currentProjectId ?? AppConfig.projectId;
  
  /// Set project
  void setProject(String projectId) {
    _jam.setProject(projectId);
    AppConfig.projectId = projectId;
  }
  
  /// Check if authenticated
  bool get isAuthenticated => _jam.isAuthenticated;
  
  /// Get project auth service
  ProjectAuthService projectAuth([String? projectId]) {
    final effectiveProjectId = projectId ?? AppConfig.projectId ?? AppConfig.defaultProjectId;
    return _jam.projectAuth(effectiveProjectId);
  }
  
  /// Get storage service
  dynamic get storage => _jam.storage;
  
  /// Get collection
  dynamic collection(String name) => _jam.collection(name);
  
  /// Logout
  void logout() {
    _jam.auth.logout();
    AppConfig.projectId = null;
  }
  
  /// Dispose
  void dispose() {
    _jam.dispose();
  }
}
