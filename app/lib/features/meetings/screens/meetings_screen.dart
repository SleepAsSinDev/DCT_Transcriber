import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/config.dart';

/// Meetings Screen
/// 
/// List all meetings with search and filter

class MeetingsScreen extends StatefulWidget {
  const MeetingsScreen({super.key});

  @override
  State<MeetingsScreen> createState() => _MeetingsScreenState();
}

class _MeetingsScreenState extends State<MeetingsScreen> {
  String _selectedFilter = 'all';
  final _searchController = TextEditingController();
  
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _meetings = [];
  
  Timer? _refreshTimer;
  
  @override
  void initState() {
    super.initState();
    _loadMeetings();
    // Auto-refresh every 10 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _loadMeetings(showLoading: false);
    });
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }
  
  Future<void> _loadMeetings({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode != 200) {
        throw Exception('Failed to load meetings: ${response.statusCode}');
      }
      
      final result = jsonDecode(response.body);
      final data = result['data'] as List? ?? [];
      
      // Parse meetings
      _meetings = data.map((item) {
        // Data might be nested in 'data' field
        final meetingData = item['data'] ?? item;
        return {
          'id': item['id'] ?? item['_id'],
          'title': meetingData['title'] ?? 'ไม่มีชื่อ',
          'status': meetingData['status'] ?? 'unknown',
          'language': meetingData['language'] ?? 'th',
          'file_name': meetingData['file_name'],
          'created_at': meetingData['created_at'] ?? item['created_at'],
          'enable_diarization': meetingData['enable_diarization'] ?? false,
        };
      }).toList();
      
      // Sort by created_at descending
      _meetings.sort((a, b) {
        final aTime = a['created_at'] ?? 0;
        final bTime = b['created_at'] ?? 0;
        return bTime.compareTo(aTime);
      });
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }
  
  List<Map<String, dynamic>> get _filteredMeetings {
    var filtered = _meetings;
    
    // Filter by status
    if (_selectedFilter != 'all') {
      filtered = filtered.where((m) {
        if (_selectedFilter == 'pending') {
          return m['status'] == 'pending' || m['status'] == 'transcribing';
        }
        return m['status'] == _selectedFilter;
      }).toList();
    }
    
    // Filter by search
    final query = _searchController.text.toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((m) {
        final title = (m['title'] ?? '').toString().toLowerCase();
        final fileName = (m['file_name'] ?? '').toString().toLowerCase();
        return title.contains(query) || fileName.contains(query);
      }).toList();
    }
    
    return filtered;
  }
  
  Future<void> _deleteMeeting(String meetingId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('ลบการประชุม', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text(
          'คุณต้องการลบ "$title" หรือไม่?\n\nการดำเนินการนี้ไม่สามารถย้อนกลับได้',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/$meetingId'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode == 200 || response.statusCode == 204) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลบการประชุมแล้ว')),
        );
        _loadMeetings();
      } else {
        throw Exception('Failed to delete');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e'), backgroundColor: AppTheme.error),
      );
    }
  }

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
              title: const Text('การประชุม'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _loadMeetings(),
                ),
              ],
            ),
            
            // Search and Filter
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Search
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'ค้นหาการประชุม...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) => setState(() {}),
                    ).animate().fadeIn(duration: 300.ms),
                    
                    const SizedBox(height: 16),
                    
                    // Filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'ทั้งหมด',
                            isSelected: _selectedFilter == 'all',
                            onTap: () => setState(() => _selectedFilter = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'เสร็จสิ้น',
                            isSelected: _selectedFilter == 'completed',
                            onTap: () => setState(() => _selectedFilter = 'completed'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'กำลังถอดเสียง',
                            isSelected: _selectedFilter == 'pending',
                            onTap: () => setState(() => _selectedFilter = 'pending'),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
                  ],
                ),
              ),
            ),
            
            // Loading / Error / Empty / List
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: AppTheme.error),
                      const SizedBox(height: 16),
                      Text('เกิดข้อผิดพลาด', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
                      const SizedBox(height: 8),
                      Text(_errorMessage!, style: TextStyle(color: AppTheme.textMuted)),
                      const SizedBox(height: 24),
                      ElevatedButton(onPressed: _loadMeetings, child: const Text('ลองใหม่')),
                    ],
                  ),
                ),
              )
            else if (_filteredMeetings.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open, size: 64, color: AppTheme.textMuted),
                      const SizedBox(height: 16),
                      Text('ยังไม่มีการประชุม', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
                      const SizedBox(height: 8),
                      Text('กดปุ่ม "สร้างใหม่" เพื่อเริ่มต้น', style: TextStyle(color: AppTheme.textMuted)),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final meeting = _filteredMeetings[index];
                      final meetingId = meeting['id'];
                      final title = meeting['title'] ?? 'ไม่มีชื่อ';
                      
                      return Dismissible(
                        key: Key(meetingId ?? index.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.error,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (direction) async {
                          return await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              backgroundColor: AppTheme.surface,
                              title: Text('ลบการประชุม', style: TextStyle(color: AppTheme.textPrimary)),
                              content: Text('ลบ "$title"?', style: TextStyle(color: AppTheme.textSecondary)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('ยกเลิก'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
                                  child: const Text('ลบ'),
                                ),
                              ],
                            ),
                          ) ?? false;
                        },
                        onDismissed: (direction) async {
                          try {
                            await http.delete(
                              Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/$meetingId'),
                              headers: {'X-API-Key': AppConfig.apiKey},
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('ลบการประชุมแล้ว')),
                            );
                            _loadMeetings(showLoading: false);
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('เกิดข้อผิดพลาด: $e'), backgroundColor: AppTheme.error),
                            );
                            _loadMeetings(showLoading: false);
                          }
                        },
                        child: _MeetingCard(
                          meeting: meeting,
                          onTap: () => context.go('/meetings/${meeting['id']}'),
                          onDelete: () => _deleteMeeting(meetingId, title),
                        ).animate()
                          .fadeIn(delay: Duration(milliseconds: 50 * (index > 10 ? 10 : index)))
                          .slideX(begin: 0.05),
                      );
                    },
                    childCount: _filteredMeetings.length,
                  ),
                ),
              ),
            
            // Bottom padding
            const SliverToBoxAdapter(
              child: SizedBox(height: 100),
            ),
          ],
        ),
      ),
      
      // FAB
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/meetings/create'),
        icon: const Icon(Icons.add),
        label: const Text('สร้างใหม่'),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? AppTheme.primaryColor 
                : AppTheme.border.withOpacity(0.5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _MeetingCard extends StatelessWidget {
  final Map<String, dynamic> meeting;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _MeetingCard({
    required this.meeting,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final title = meeting['title'] ?? 'ไม่มีชื่อ';
    final status = meeting['status'] ?? 'unknown';
    final createdAt = meeting['created_at'];
    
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
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _InfoChip(
                      icon: Icons.calendar_today_outlined,
                      label: _formatDate(createdAt),
                    ),
                    const SizedBox(width: 16),
                    _InfoChip(
                      icon: Icons.language,
                      label: _getLanguageName(meeting['language']),
                    ),
                  ],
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
    if (diff.inDays < 7) return '${diff.inDays} วันที่แล้ว';
    
    return DateFormat('d MMM yyyy', 'th').format(date);
  }
  
  String _getLanguageName(String? code) {
    switch (code) {
      case 'th': return 'ไทย';
      case 'en': return 'English';
      case 'ja': return '日本語';
      default: return code ?? 'ไทย';
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;
    
    switch (status) {
      case 'completed':
        color = AppTheme.success;
        text = 'เสร็จสิ้น';
        break;
      case 'transcribing':
        color = AppTheme.primaryColor;
        text = 'กำลังถอด';
        break;
      case 'pending':
        color = AppTheme.accentOrange;
        text = 'รอดำเนินการ';
        break;
      case 'failed':
        color = AppTheme.error;
        text = 'ล้มเหลว';
        break;
      default:
        color = AppTheme.textMuted;
        text = 'ไม่ทราบ';
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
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
                  color: color,
                ),
              ),
            ),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textMuted),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}
