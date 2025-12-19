import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme.dart';
import '../widgets/stats_card.dart';
import '../widgets/recent_meetings_card.dart';
import '../widgets/quick_actions_card.dart';

/// Home Screen
/// 
/// Dashboard with stats, recent meetings, and quick actions

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverAppBar(
              floating: true,
              backgroundColor: AppTheme.background,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'สวัสดี 👋',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const Text(
                    'DCT Transcriber',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                  onPressed: () {},
                ),
                const SizedBox(width: 8),
              ],
            ),
            
            // Content
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Quick Actions
                  const QuickActionsCard().animate()
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.1),
                  
                  const SizedBox(height: 24),
                  
                  // Stats Grid
                  const StatsCard().animate()
                    .fadeIn(delay: 100.ms, duration: 400.ms)
                    .slideY(begin: 0.1),
                  
                  const SizedBox(height: 24),
                  
                  // Recent Meetings
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'การประชุมล่าสุด',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go('/meetings'),
                        child: const Text('ดูทั้งหมด'),
                      ),
                    ],
                  ).animate()
                    .fadeIn(delay: 200.ms, duration: 400.ms),
                  
                  const SizedBox(height: 12),
                  
                  const RecentMeetingsCard().animate()
                    .fadeIn(delay: 300.ms, duration: 400.ms)
                    .slideY(begin: 0.1),
                  
                  const SizedBox(height: 100), // Bottom padding for nav bar
                ]),
              ),
            ),
          ],
        ),
      ),
      
      // FAB
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/meetings/create'),
        icon: const Icon(Icons.add),
        label: const Text('สร้างการประชุม'),
      ).animate()
        .fadeIn(delay: 500.ms)
        .slideY(begin: 0.5),
    );
  }
}
