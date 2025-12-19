import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/config.dart';

/// Recent Meetings Card
/// 
/// Shows list of recent meetings from API

class RecentMeetingsCard extends StatefulWidget {
  const RecentMeetingsCard({super.key});

  @override
  State<RecentMeetingsCard> createState() => _RecentMeetingsCardState();
}

class _RecentMeetingsCardState extends State<RecentMeetingsCard> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _meetings = [];
  
  @override
  void initState() {
    super.initState();
    _loadMeetings();
  }
  
  Future<void> _loadMeetings() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings?limit=5'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        final data = result['data'] as List? ?? [];
        
        _meetings = data.map((item) {
          final meetingData = item['data'] ?? item;
          return {
            'id': item['id'] ?? item['_id'],
            'title': meetingData['title'] ?? 'ไม่มีชื่อ',
            'status': meetingData['status'] ?? 'unknown',
            'created_at': meetingData['created_at'] ?? item['created_at'],
          };
        }).toList();
        
        // Sort by created_at descending
        _meetings.sort((a, b) {
          final aTime = a['created_at'] ?? 0;
          final bTime = b['created_at'] ?? 0;
          return bTime.compareTo(aTime);
        });
        
        // Take only first 3
        if (_meetings.length > 3) {
          _meetings = _meetings.sublist(0, 3);
        }
      }
    } catch (e) {
      debugPrint('Error loading meetings: $e');
    }
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    if (_meetings.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.border.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(
              Icons.record_voice_over_outlined,
              size: 48,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 16),
            Text(
              'ยังไม่มีการประชุม',
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'สร้างการประชุมใหม่เพื่อเริ่มต้น',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _meetings.map((meeting) {
        return _MeetingItem(meeting: meeting);
      }).toList(),
    );
  }
}

class _MeetingItem extends StatelessWidget {
  final Map<String, dynamic> meeting;

  const _MeetingItem({required this.meeting});

  @override
  Widget build(BuildContext context) {
    final title = meeting['title'] ?? 'ไม่มีชื่อ';
    final status = meeting['status'] ?? 'unknown';
    final meetingId = meeting['id'];
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.border.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (meetingId != null) {
              context.go('/meetings/$meetingId');
            }
          },
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Status indicator
                Container(
                  width: 4,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _getStatusColor(status),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Meeting info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: AppTheme.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(meeting['created_at']),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status == 'transcribing' || status == 'pending')
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _getStatusColor(status),
                            ),
                          ),
                        ),
                      Text(
                        _getStatusText(status),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _getStatusColor(status),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(width: 8),
                
                Icon(
                  Icons.chevron_right,
                  color: AppTheme.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'ไม่ระบุ';
    
    DateTime? date;
    if (timestamp is int) {
      date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    } else if (timestamp is String) {
      date = DateTime.tryParse(timestamp);
    }
    
    if (date == null) return 'ไม่ระบุ';
    
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inMinutes < 1) return 'ตอนนี้';
    if (diff.inMinutes < 60) return '${diff.inMinutes} นาทีที่แล้ว';
    if (diff.inHours < 24) return '${diff.inHours} ชั่วโมงที่แล้ว';
    if (diff.inDays == 1) return 'เมื่อวาน';
    
    return DateFormat('d MMM', 'th').format(date);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return AppTheme.success;
      case 'transcribing':
        return AppTheme.primaryColor;
      case 'pending':
        return AppTheme.accentOrange;
      case 'failed':
        return AppTheme.error;
      default:
        return AppTheme.textMuted;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'completed':
        return 'เสร็จสิ้น';
      case 'transcribing':
        return 'กำลังถอด';
      case 'pending':
        return 'รอดำเนินการ';
      case 'failed':
        return 'ล้มเหลว';
      default:
        return 'ไม่ทราบ';
    }
  }
}
