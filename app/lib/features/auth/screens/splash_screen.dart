import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../providers/auth_provider.dart';

/// Splash Screen
/// 
/// Check authentication and navigate accordingly

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _status = 'กำลังโหลด...';
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuth();
    });
  }
  
  Future<void> _checkAuth() async {
    try {
      setState(() => _status = 'กำลังเริ่มต้น...');
      
      // Wait for animation
      await Future.delayed(const Duration(milliseconds: 1500));
      
      if (!mounted) return;
      
      setState(() => _status = 'กำลังตรวจสอบการเข้าสู่ระบบ...');
      
      final authProvider = context.read<AuthProvider>();
      
      try {
        await authProvider.init();
      } catch (e) {
        debugPrint('Auth init error: $e');
        // Continue to login even if init fails
      }
      
      if (!mounted) return;
      
      setState(() => _status = 'กำลังนำทาง...');
      
      await Future.delayed(const Duration(milliseconds: 300));
      
      if (!mounted) return;
      
      if (authProvider.isAuthenticated) {
        context.go('/home');
      } else {
        context.go('/login');
      }
    } catch (e) {
      debugPrint('Splash error: $e');
      if (mounted) {
        setState(() => _status = 'เกิดข้อผิดพลาด: $e');
        // Navigate to login anyway after delay
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          context.go('/login');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: AppTheme.glowShadow,
                ),
                child: const Icon(
                  Icons.record_voice_over,
                  size: 60,
                  color: Colors.white,
                ),
              ).animate()
                .fadeIn(duration: 600.ms)
                .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1)),
              
              const SizedBox(height: 32),
              
              // App name
              Text(
                'DCT Transcriber',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ).animate()
                .fadeIn(delay: 300.ms, duration: 600.ms)
                .slideY(begin: 0.3, end: 0),
              
              const SizedBox(height: 8),
              
              // Tagline
              Text(
                'ถอดเสียงการประชุมอัจฉริยะ',
                style: TextStyle(
                  fontSize: 16,
                  color: AppTheme.textSecondary,
                ),
              ).animate()
                .fadeIn(delay: 500.ms, duration: 600.ms),
              
              const SizedBox(height: 48),
              
              // Loading indicator
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
                ),
              ).animate()
                .fadeIn(delay: 800.ms, duration: 400.ms),
              
              const SizedBox(height: 16),
              
              Text(
                _status,
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textMuted,
                ),
                textAlign: TextAlign.center,
              ).animate()
                .fadeIn(delay: 1000.ms, duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}
