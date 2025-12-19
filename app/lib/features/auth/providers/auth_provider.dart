import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jam_server_sdk/jam.dart';
import '../../../core/config.dart';

/// Auth Provider
/// 
/// Manages user authentication state with Jam Server
/// Uses SharedPreferences for storage

class AuthProvider with ChangeNotifier {
  static final AuthProvider _instance = AuthProvider._internal();
  factory AuthProvider() => _instance;
  AuthProvider._internal();
  
  // Shared preferences
  SharedPreferences? _prefs;
  
  // Jam SDK instance
  Jam? _jam;
  
  // Auth state
  bool _isAuthenticated = false;
  bool _isLoading = false;
  String? _error;
  ProjectUser? _currentUser;
  String? _projectToken;
  
  // Keys for storage
  static const String _tokenKey = 'dct_project_token';
  static const String _userEmailKey = 'dct_user_email';
  static const String _projectIdKey = 'dct_project_id';
  static const String _authTypeKey = 'dct_auth_type';
  
  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ProjectUser? get currentUser => _currentUser;
  Jam? get jam => _jam;
  
  // Storage methods
  Future<String?> _readStorage(String key) async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!.getString(key);
  }
  
  Future<void> _writeStorage(String key, String value) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(key, value);
  }
  
  Future<void> _deleteStorage(String key) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.remove(key);
  }
  
  /// Initialize the auth provider
  Future<void> init() async {
    _setLoading(true);
    
    try {
      // Initialize Jam SDK with API key from config
      _jam = Jam(AppConfig.apiBaseUrl, apiKey: AppConfig.apiKey);
      
      // Check for saved token
      final savedToken = await _readStorage(_tokenKey);
      final savedProjectId = await _readStorage(_projectIdKey);
      
      if (savedToken != null && savedProjectId != null) {
        // Try to restore session
        _jam!.setProject(savedProjectId);
        AppConfig.projectId = savedProjectId;
        
        final auth = _jam!.projectAuth(savedProjectId);
        auth.setToken(savedToken);
        
        try {
          // Verify token is still valid
          final user = await auth.me();
          _currentUser = user;
          _projectToken = savedToken;
          _isAuthenticated = true;
        } catch (e) {
          // Token expired, clear stored data
          await _clearStoredAuth();
        }
      }
    } catch (e) {
      debugPrint('Auth init error: $e');
      _error = 'Failed to initialize: ${e.toString()}';
    }
    
    _setLoading(false);
  }
  
  /// Login with email and password
  Future<bool> login({
    required String email,
    required String password,
    String? projectId,
  }) async {
    _setLoading(true);
    _error = null;
    
    final effectiveProjectId = projectId ?? AppConfig.defaultProjectId;
    
    try {
      _jam ??= Jam(AppConfig.apiBaseUrl, apiKey: AppConfig.apiKey);
      _jam!.setProject(effectiveProjectId);
      AppConfig.projectId = effectiveProjectId;
      
      final auth = _jam!.projectAuth(effectiveProjectId);
      final response = await auth.login(email: email, password: password);
      
      _currentUser = response.user;
      _projectToken = response.token;
      _isAuthenticated = true;
      
      // Save auth data
      if (response.token != null) {
        await _writeStorage(_tokenKey, response.token!);
      }
      await _writeStorage(_userEmailKey, email);
      await _writeStorage(_projectIdKey, effectiveProjectId);
      
      _setLoading(false);
      return true;
    } on JamException catch (e) {
      _error = _parseError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _error = 'เกิดข้อผิดพลาด: ${e.toString()}';
      _setLoading(false);
      return false;
    }
  }
  
  /// Register a new user
  Future<bool> register({
    required String email,
    required String password,
    String? username,
    String? projectId,
  }) async {
    _setLoading(true);
    _error = null;
    
    final effectiveProjectId = projectId ?? AppConfig.defaultProjectId;
    
    try {
      _jam ??= Jam(AppConfig.apiBaseUrl, apiKey: AppConfig.apiKey);
      _jam!.setProject(effectiveProjectId);
      AppConfig.projectId = effectiveProjectId;
      
      final auth = _jam!.projectAuth(effectiveProjectId);
      final response = await auth.register(
        email: email,
        password: password,
        username: username ?? email.split('@').first,
      );
      
      _currentUser = response.user;
      _projectToken = response.token;
      _isAuthenticated = true;
      
      // Save auth data
      if (response.token != null) {
        await _writeStorage(_tokenKey, response.token!);
      }
      await _writeStorage(_userEmailKey, email);
      await _writeStorage(_projectIdKey, effectiveProjectId);
      
      _setLoading(false);
      return true;
    } on JamException catch (e) {
      _error = _parseError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _error = 'เกิดข้อผิดพลาด: ${e.toString()}';
      _setLoading(false);
      return false;
    }
  }
  
  /// Forgot password
  Future<bool> forgotPassword({
    required String email,
    String? projectId,
  }) async {
    _setLoading(true);
    _error = null;
    
    final effectiveProjectId = projectId ?? AppConfig.defaultProjectId;
    
    try {
      _jam ??= Jam(AppConfig.apiBaseUrl, apiKey: AppConfig.apiKey);
      final auth = _jam!.projectAuth(effectiveProjectId);
      await auth.forgotPassword(email);
      
      _setLoading(false);
      return true;
    } on JamException catch (e) {
      _error = _parseError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _error = 'เกิดข้อผิดพลาด: ${e.toString()}';
      _setLoading(false);
      return false;
    }
  }
  
  /// Reset password with OTP
  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
    String? projectId,
  }) async {
    _setLoading(true);
    _error = null;
    
    final effectiveProjectId = projectId ?? AppConfig.defaultProjectId;
    
    try {
      _jam ??= Jam(AppConfig.apiBaseUrl, apiKey: AppConfig.apiKey);
      final auth = _jam!.projectAuth(effectiveProjectId);
      await auth.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      
      _setLoading(false);
      return true;
    } on JamException catch (e) {
      _error = _parseError(e.message);
      _setLoading(false);
      return false;
    } catch (e) {
      _error = 'เกิดข้อผิดพลาด: ${e.toString()}';
      _setLoading(false);
      return false;
    }
  }
  
  /// Update user profile
  Future<bool> updateProfile({
    String? username,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_isAuthenticated || _jam == null) return false;
    
    _setLoading(true);
    _error = null;
    
    try {
      final projectId = AppConfig.projectId ?? AppConfig.defaultProjectId;
      final auth = _jam!.projectAuth(projectId);
      await auth.updateProfile(
        username: username,
        metadata: metadata,
      );
      
      // Refresh user data after update
      _currentUser = await auth.me();
      
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'เกิดข้อผิดพลาด: ${e.toString()}';
      _setLoading(false);
      return false;
    }
  }
  
  /// Logout
  Future<void> logout() async {
    _setLoading(true);
    
    try {
      if (_jam != null && _isAuthenticated) {
        final projectId = AppConfig.projectId ?? AppConfig.defaultProjectId;
        final auth = _jam!.projectAuth(projectId);
        await auth.logout();
      }
    } catch (e) {
      // Ignore logout errors
    }
    
    await _clearStoredAuth();
    
    _isAuthenticated = false;
    _currentUser = null;
    _projectToken = null;
    _jam = null;
    
    _setLoading(false);
  }
  
  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
  
  // Private methods
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
  
  Future<void> _clearStoredAuth() async {
    await _deleteStorage(_tokenKey);
    await _deleteStorage(_userEmailKey);
    await _deleteStorage(_projectIdKey);
    await _deleteStorage(_authTypeKey);
  }
  
  String _parseError(String message) {
    // Translate common errors to Thai
    if (message.contains('Invalid credentials') || 
        message.contains('invalid_credentials')) {
      return 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
    }
    if (message.contains('User already exists') ||
        message.contains('email already registered')) {
      return 'อีเมลนี้ถูกใช้งานแล้ว';
    }
    if (message.contains('Invalid email')) {
      return 'รูปแบบอีเมลไม่ถูกต้อง';
    }
    if (message.contains('Password too weak')) {
      return 'รหัสผ่านไม่ปลอดภัยเพียงพอ';
    }
    if (message.contains('User not found')) {
      return 'ไม่พบผู้ใช้งานนี้';
    }
    if (message.contains('Invalid OTP') || message.contains('Invalid code')) {
      return 'รหัส OTP ไม่ถูกต้อง';
    }
    if (message.contains('network') || message.contains('connection')) {
      return 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้';
    }
    return message;
  }
}
