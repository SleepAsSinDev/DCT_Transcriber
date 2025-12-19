import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'theme.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/meetings/screens/meetings_screen.dart';
import '../features/meetings/screens/meeting_detail_screen.dart';
import '../features/meetings/screens/create_meeting_screen.dart';
import '../features/files/screens/files_screen.dart';
import '../features/files/screens/file_detail_screen.dart';
import '../features/transcription/screens/transcription_screen.dart';
import '../features/settings/screens/settings_screen.dart';

/// App Router Configuration
/// 
/// Uses GoRouter for declarative routing

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    routes: [
      // Splash Screen
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      
      // Auth Routes
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      
      // Main App Shell with Bottom Navigation
      ShellRoute(
        builder: (context, state, child) {
          return MainShell(child: child);
        },
        routes: [
          // Home
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (context, state) => const HomeScreen(),
          ),
          
          // Meetings
          GoRoute(
            path: '/meetings',
            name: 'meetings',
            builder: (context, state) => const MeetingsScreen(),
          ),
          
          // Files
          GoRoute(
            path: '/files',
            name: 'files',
            builder: (context, state) => const FilesScreen(),
          ),
          
          // Settings
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      
      // Meeting Routes (outside shell)
      GoRoute(
        path: '/meetings/create',
        name: 'create-meeting',
        builder: (context, state) => const CreateMeetingScreen(),
      ),
      GoRoute(
        path: '/meetings/:id',
        name: 'meeting-detail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return MeetingDetailScreen(meetingId: id);
        },
      ),
      
      // File detail (outside shell)
      GoRoute(
        path: '/files/:id',
        name: 'file-detail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return FileDetailScreen(fileId: id);
        },
      ),
      
      // Transcription fullscreen view
      GoRoute(
        path: '/transcription/:meetingId',
        name: 'transcription',
        builder: (context, state) {
          final meetingId = state.pathParameters['meetingId']!;
          return TranscriptionScreen(meetingId: meetingId);
        },
      ),
    ],
    
    // Error handling
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'หน้าไม่พบ',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.uri.toString(),
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('กลับหน้าหลัก'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Main Shell Widget
/// 
/// Contains bottom navigation bar

class MainShell extends StatelessWidget {
  final Widget child;
  
  const MainShell({super.key, required this.child});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context),
        onDestinationSelected: (index) => _onItemTapped(context, index),
        backgroundColor: AppTheme.surface,
        indicatorColor: AppTheme.primaryColor.withValues(alpha: 0.2),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: AppTheme.textSecondary),
            selectedIcon: Icon(Icons.home, color: AppTheme.primaryColor),
            label: 'หน้าหลัก',
          ),
          NavigationDestination(
            icon: Icon(Icons.record_voice_over_outlined, color: AppTheme.textSecondary),
            selectedIcon: Icon(Icons.record_voice_over, color: AppTheme.primaryColor),
            label: 'การประชุม',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined, color: AppTheme.textSecondary),
            selectedIcon: Icon(Icons.folder, color: AppTheme.primaryColor),
            label: 'ไฟล์',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, color: AppTheme.textSecondary),
            selectedIcon: Icon(Icons.settings, color: AppTheme.primaryColor),
            label: 'ตั้งค่า',
          ),
        ],
      ),
    );
  }
  
  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/meetings')) return 1;
    if (location.startsWith('/files')) return 2;
    if (location.startsWith('/settings')) return 3;
    return 0;
  }
  
  void _onItemTapped(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/meetings');
        break;
      case 2:
        context.go('/files');
        break;
      case 3:
        context.go('/settings');
        break;
    }
  }
}
