import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme.dart';
import '../../../core/config.dart';

/// Stats Card
/// 
/// Displays meeting and transcription statistics from API

class StatsCard extends StatefulWidget {
  const StatsCard({super.key});

  @override
  State<StatsCard> createState() => _StatsCardState();
}

class _StatsCardState extends State<StatsCard> {
  int _meetingsCount = 0;
  int _filesCount = 0;
  int _completedCount = 0;
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadStats();
  }
  
  Future<void> _loadStats() async {
    try {
      // Load meetings count
      final meetingsResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (meetingsResponse.statusCode == 200) {
        final result = jsonDecode(meetingsResponse.body);
        final data = result['data'] as List? ?? [];
        _meetingsCount = data.length;
        
        // Count completed
        _completedCount = data.where((m) {
          final meetingData = m['data'] ?? m;
          return meetingData['status'] == 'completed';
        }).length;
      }
      
      // Load files count
      final filesResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/storage/files'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (filesResponse.statusCode == 200) {
        final result = jsonDecode(filesResponse.body);
        final files = result['files'] as List? ?? result['data'] as List? ?? [];
        _filesCount = files.length;
      }
    } catch (e) {
      debugPrint('Error loading stats: $e');
    }
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Row(
        children: [
          Expanded(child: _StatItemLoading()),
          const SizedBox(width: 12),
          Expanded(child: _StatItemLoading()),
          const SizedBox(width: 12),
          Expanded(child: _StatItemLoading()),
        ],
      );
    }
    
    return Row(
      children: [
        Expanded(
          child: _StatItem(
            icon: Icons.record_voice_over,
            iconColor: AppTheme.primaryColor,
            value: '$_meetingsCount',
            label: 'การประชุม',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatItem(
            icon: Icons.check_circle,
            iconColor: AppTheme.success,
            value: '$_completedCount',
            label: 'เสร็จสิ้น',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatItem(
            icon: Icons.folder,
            iconColor: AppTheme.accentOrange,
            value: '$_filesCount',
            label: 'ไฟล์',
          ),
        ),
      ],
    );
  }
}

class _StatItemLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.border.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 30,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 50,
            height: 12,
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _StatItem({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.border.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
