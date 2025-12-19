import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/config.dart';

/// Meeting Detail Screen
/// 
/// Shows meeting details, transcription, and attachments

class MeetingDetailScreen extends StatefulWidget {
  final String meetingId;
  
  const MeetingDetailScreen({super.key, required this.meetingId});

  @override
  State<MeetingDetailScreen> createState() => _MeetingDetailScreenState();
}

class _MeetingDetailScreenState extends State<MeetingDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _meeting;
  List<Map<String, dynamic>> _segments = [];
  
  // Auto-polling timer for transcription status
  Timer? _pollingTimer;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadMeeting();
  }
  
  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }
  
  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      final status = _meeting?['status'];
      if (status == 'pending' || status == 'transcribing') {
        _loadMeeting(showLoading: false);
      } else {
        // Stop polling when completed or failed
        timer.cancel();
      }
    });
  }
  
  Future<void> _loadMeeting({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    
    try {
      // Load meeting data
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/${widget.meetingId}'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode != 200) {
        throw Exception('Failed to load meeting: ${response.statusCode}');
      }
      
      final result = jsonDecode(response.body);
      _meeting = result['data'] ?? result;
      
      // Try to load transcription segments
      await _loadTranscription();
      
      // Start polling if transcription is in progress
      final status = _meeting?['status'];
      if (status == 'pending' || status == 'transcribing') {
        _startPolling();
      } else {
        _pollingTimer?.cancel();
      }
      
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
  
  Future<void> _loadTranscription() async {
    print('DEBUG: Starting _loadTranscription for meetingId: ${widget.meetingId}');
    print('DEBUG: Current segments count: ${_segments.length}');
    
    try {
      // 1. First check Job Status and Result
      final jobId = _meeting?['job_id'];
      if (jobId != null) { // Removed _segments.isEmpty condition
        final jobResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/api/jobs/$jobId'),
          headers: {'X-API-Key': AppConfig.apiKey},
        );
        
        if (jobResponse.statusCode == 200) {
          final jobData = jsonDecode(jobResponse.body);
          final result = jobData['result'];
          
          // Check for transcription_id in result (NEW METHOD)
          if (result != null && result['transcription_id'] != null) {
            final transcriptionId = result['transcription_id'];
            print('DEBUG: Found transcription_id in job: $transcriptionId');
            
            // Fetch clean transcription from API
            final transResponse = await http.get(
              Uri.parse('${AppConfig.apiBaseUrl}/api/transcriptions/$transcriptionId'),
              headers: {'X-API-Key': AppConfig.apiKey},
            );
            
            if (transResponse.statusCode == 200) {
              final transData = jsonDecode(transResponse.body);
              final data = transData['data'] ?? transData; // Handle both formats
              if (data['segments'] != null) {
                print('DEBUG: Loaded segments from transcription API');
                final segments = data['segments'] as List;
                _segments = segments.map((s) => s as Map<String, dynamic>).toList();
              }
            }
          }
          
          // Fallback: Use segments directly from Job Result (OLD METHOD)
          if (_segments.isEmpty && result != null && result['segments'] != null) {
             print('DEBUG: Loading segments directly from Job Result');
             final segments = result['segments'] as List;
             _segments = segments.map((s) => s as Map<String, dynamic>).toList();
          }

          // Complete meeting status if job is done
          if (jobData['status'] == 'completed' && _meeting?['status'] != 'completed') {
             await http.put(
              Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/${widget.meetingId}'),
              headers: {
                'X-API-Key': AppConfig.apiKey,
                'Content-Type': 'application/json',
              },
              body: jsonEncode({'status': 'completed'}),
            );
            _meeting?['status'] = 'completed';
          }
        }
      }
      
      // 2. Fallback: Search Transcriptions by Meeting ID
      if (_segments.isEmpty) {
        final response = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/api/transcriptions?meeting_id=${widget.meetingId}'),
          headers: {'X-API-Key': AppConfig.apiKey},
        );
        
        if (response.statusCode == 200) {
          final result = jsonDecode(response.body);
          List transcriptions = [];
          
          if (result is List) {
            transcriptions = result;
          } else if (result['data'] is List) {
            transcriptions = result['data'];
          }
          
          if (transcriptions.isNotEmpty) {
            final latestTranscription = transcriptions.first;
            final data = latestTranscription['data'] ?? latestTranscription;
            final segments = data['segments'] as List? ?? [];
             print('DEBUG: Loaded segments from search API');
            _segments = segments.map((s) => s as Map<String, dynamic>).toList();
          }
        }
      }
      
      // 3. Last resort: Check embedded segments in meeting data
      if (_segments.isEmpty && _meeting?['segments'] != null) {
        _segments = (_meeting!['segments'] as List).cast<Map<String, dynamic>>();
      }
      
    } catch (e) {
      debugPrint('Error loading transcription: $e');
    }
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
    
    return DateFormat('d MMM yyyy', 'th').format(date);
  }
  
  String _getStatus() {
    final status = _meeting?['status'] ?? 'unknown';
    switch (status) {
      case 'pending': return 'รอดำเนินการ';
      case 'transcribing': return 'กำลังถอดเสียง';
      case 'completed': return 'เสร็จสิ้น';
      case 'failed': return 'ล้มเหลว';
      default: return status;
    }
  }
  
  Color _getStatusColor() {
    final status = _meeting?['status'] ?? 'unknown';
    switch (status) {
      case 'pending': return AppTheme.accentOrange;
      case 'transcribing': return AppTheme.primaryColor;
      case 'completed': return AppTheme.success;
      case 'failed': return AppTheme.error;
      default: return AppTheme.textMuted;
    }
  }
  
  // Cancel transcription job
  Future<void> _cancelTranscription() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('ยกเลิกการถอดเสียง', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('คุณต้องการยกเลิกการถอดเสียงหรือไม่?', style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ไม่'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('ยกเลิก'),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      final jobId = _meeting?['job_id'];
      
      // Cancel job if exists
      if (jobId != null) {
        await http.delete(
          Uri.parse('${AppConfig.apiBaseUrl}/api/jobs/$jobId'),
          headers: {'X-API-Key': AppConfig.apiKey},
        );
      }
      
      // Update meeting status to cancelled
      await http.put(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/${widget.meetingId}'),
        headers: {
          'X-API-Key': AppConfig.apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': 'cancelled'}),
      );
      
      _pollingTimer?.cancel();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ยกเลิกการถอดเสียงแล้ว')),
        );
        _loadMeeting();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }
  
  // Delete meeting
  Future<void> _deleteMeeting() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('ลบการประชุม', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text(
          'คุณต้องการลบการประชุมนี้หรือไม่?\n\nการดำเนินการนี้ไม่สามารถย้อนกลับได้',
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
      // Cancel any running job first
      final jobId = _meeting?['job_id'];
      if (jobId != null) {
        try {
          await http.delete(
            Uri.parse('${AppConfig.apiBaseUrl}/api/jobs/$jobId'),
            headers: {'X-API-Key': AppConfig.apiKey},
          );
        } catch (e) {
          // Ignore job cancel errors
        }
      }
      
      // Delete transcription records
      try {
        final transResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/api/db/transcriptions?meeting_id=${widget.meetingId}'),
          headers: {'X-API-Key': AppConfig.apiKey},
        );
        if (transResponse.statusCode == 200) {
          final data = jsonDecode(transResponse.body);
          final transcriptions = data['data'] as List? ?? [];
          for (final trans in transcriptions) {
            final transId = trans['id'] ?? trans['_id'];
            if (transId != null) {
              await http.delete(
                Uri.parse('${AppConfig.apiBaseUrl}/api/db/transcriptions/$transId'),
                headers: {'X-API-Key': AppConfig.apiKey},
              );
            }
          }
        }
      } catch (e) {
        // Ignore transcription delete errors
      }
      
      // Delete meeting
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/${widget.meetingId}'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode == 200 || response.statusCode == 204) {
        _pollingTimer?.cancel();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ลบการประชุมแล้ว')),
          );
          context.go('/meetings');
        }
      } else {
        throw Exception('Failed to delete: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(backgroundColor: AppTheme.background),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(backgroundColor: AppTheme.background),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: AppTheme.error),
              const SizedBox(height: 16),
              Text('เกิดข้อผิดพลาด', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(_errorMessage!, style: TextStyle(color: AppTheme.textMuted), textAlign: TextAlign.center),
              ),
              const SizedBox(height: 24),
              ElevatedButton(onPressed: _loadMeeting, child: const Text('ลองใหม่')),
            ],
          ),
        ),
      );
    }
    
    final title = _meeting?['title'] ?? 'ไม่มีชื่อ';
    final language = _meeting?['language'] ?? 'th';
    final diarization = _meeting?['enable_diarization'] == true;
    
    // Get unique speakers
    final speakers = _segments.map((s) => s['speaker'] ?? 'SPEAKER_00').toSet().toList();
    speakers.sort();
    
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            expandedHeight: 200,
            backgroundColor: AppTheme.background,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.primaryColor.withOpacity(0.3),
                      AppTheme.background,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _InfoTag(
                              icon: Icons.calendar_today,
                              label: _formatDate(_meeting?['created_at']),
                            ),
                            const SizedBox(width: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getStatusColor().withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _getStatus(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _getStatusColor(),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (speakers.isNotEmpty) ...[
                              const SizedBox(width: 16),
                              _InfoTag(
                                icon: Icons.people,
                                label: '${speakers.length} คน',
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadMeeting,
              ),
              IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () => _showOptions(context),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'ถอดเสียง'),
                Tab(text: 'ไฟล์แนบ'),
                Tab(text: 'รายละเอียด'),
              ],
              indicatorColor: AppTheme.primaryColor,
              labelColor: AppTheme.primaryColor,
              unselectedLabelColor: AppTheme.textSecondary,
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            // Transcription Tab
            _TranscriptionTabContent(
              segments: _segments,
              status: _meeting?['status'] ?? 'pending',
              onRefresh: _loadMeeting,
            ),
            
            // Attachments Tab
            _AttachmentsTab(meetingId: widget.meetingId, fileName: _meeting?['file_name']),
            
            // Details Tab
            _DetailsTabContent(
              meeting: _meeting,
              segments: _segments,
              speakers: speakers,
              meetingId: widget.meetingId,
              onSaved: _loadMeeting,
            ),
          ],
        ),
      ),
      
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border(top: BorderSide(color: AppTheme.border.withOpacity(0.3))),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.download),
                label: const Text('ส่งออก'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  context.go('/transcription/${widget.meetingId}');
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('ดูถอดเสียง'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  void _showOptions(BuildContext context) {
    final status = _meeting?['status'];
    final canCancel = status == 'pending' || status == 'transcribing';
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('แชร์'),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('คัดลอกข้อความ'),
              onTap: () => Navigator.pop(ctx),
            ),
            if (canCancel)
              ListTile(
                leading: Icon(Icons.cancel, color: AppTheme.accentOrange),
                title: Text('ยกเลิกการถอดเสียง', style: TextStyle(color: AppTheme.accentOrange)),
                onTap: () {
                  Navigator.pop(ctx);
                  _cancelTranscription();
                },
              ),
            ListTile(
              leading: Icon(Icons.delete, color: AppTheme.error),
              title: Text('ลบการประชุม', style: TextStyle(color: AppTheme.error)),
              onTap: () {
                Navigator.pop(ctx);
                _deleteMeeting();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textMuted),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _TranscriptionTabContent extends StatelessWidget {
  final List<Map<String, dynamic>> segments;
  final String status;
  final VoidCallback onRefresh;

  const _TranscriptionTabContent({
    required this.segments,
    required this.status,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (status == 'pending' || status == 'transcribing') {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(
              status == 'pending' ? 'รอดำเนินการ...' : 'กำลังถอดเสียง...',
              style: TextStyle(fontSize: 18, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'กรุณารอสักครู่',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('รีเฟรช'),
            ),
          ],
        ),
      );
    }
    
    if (segments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.text_snippet_outlined, size: 64, color: AppTheme.textMuted),
            const SizedBox(height: 16),
            Text('ไม่พบข้อความถอดเสียง', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('รีเฟรช'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: segments.length,
      itemBuilder: (context, index) {
        final segment = segments[index];
        final speaker = segment['speaker'] ?? 'SPEAKER_00';
        final speakerIndex = int.tryParse(speaker.replaceAll('SPEAKER_', '')) ?? 0;
        final text = segment['text'] ?? '';
        final start = (segment['start'] as num?)?.toDouble() ?? 0;
        
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.getSpeakerColor(speakerIndex),
                child: Text(
                  '${speakerIndex + 1}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'ผู้พูด ${speakerIndex + 1}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.getSpeakerColor(speakerIndex),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(start),
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: TextStyle(fontSize: 15, color: AppTheme.textPrimary, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate()
          .fadeIn(delay: Duration(milliseconds: 30 * (index > 10 ? 10 : index)))
          .slideX(begin: 0.03);
      },
    );
  }
  
  String _formatTime(double seconds) {
    final mins = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

class _AttachmentsTab extends StatelessWidget {
  final String meetingId;
  final String? fileName;

  const _AttachmentsTab({required this.meetingId, this.fileName});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (fileName != null)
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border.withOpacity(0.3)),
            ),
            child: ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.audio_file, color: AppTheme.secondaryColor),
              ),
              title: Text(fileName!, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: const Text('ไฟล์เสียงต้นฉบับ'),
              trailing: IconButton(
                icon: const Icon(Icons.download),
                onPressed: () {},
              ),
            ),
          ),
      ],
    );
  }
}

class _DetailsTabContent extends StatefulWidget {
  final Map<String, dynamic>? meeting;
  final List<Map<String, dynamic>> segments;
  final List<dynamic> speakers;
  final String meetingId;
  final VoidCallback onSaved;

  const _DetailsTabContent({
    required this.meeting,
    required this.segments,
    required this.speakers,
    required this.meetingId,
    required this.onSaved,
  });

  @override
  State<_DetailsTabContent> createState() => _DetailsTabContentState();
}

class _DetailsTabContentState extends State<_DetailsTabContent> {
  final Map<String, TextEditingController> _speakerControllers = {};
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    _speakerControllers.clear();
    for (final speaker in widget.speakers) {
      final speakerId = speaker.toString();
      // Check if speaker already has custom name (not SPEAKER_XX format)
      final defaultName = speakerId.startsWith('SPEAKER_') 
          ? 'ผู้พูด ${int.tryParse(speakerId.replaceAll('SPEAKER_', '')) ?? 0 + 1}'
          : speakerId;
      _speakerControllers[speakerId] = TextEditingController(text: defaultName);
    }
  }

  @override
  void didUpdateWidget(_DetailsTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speakers != widget.speakers) {
      _initControllers();
    }
  }

  @override
  void dispose() {
    for (final controller in _speakerControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _saveSpeakerNames() async {
    setState(() => _isSaving = true);

    try {
      // Build speaker mapping
      final speakerMapping = <String, String>{};
      for (final entry in _speakerControllers.entries) {
        final speakerId = entry.key;
        final newName = entry.value.text.trim();
        if (newName.isNotEmpty) {
          speakerMapping[speakerId] = newName;
        }
      }

      // First, get the transcription ID from the job
      final jobId = widget.meeting?['job_id'];
      if (jobId == null) {
        throw Exception('ไม่พบ Job ID');
      }

      // Get job to find transcription result
      final jobResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/jobs/$jobId'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );

      if (jobResponse.statusCode != 200) {
        throw Exception('ไม่สามารถโหลดข้อมูล Job ได้');
      }

      final jobData = jsonDecode(jobResponse.body);
      
      // Try to find transcription ID from result
      String? transcriptionId;
      
      // Check if there's a transcription_id in the result
      if (jobData['result'] != null && jobData['result']['transcription_id'] != null) {
        transcriptionId = jobData['result']['transcription_id'];
      }
      
      // If not found, try to find transcription from database using meeting_id
      if (transcriptionId == null) {
        final transResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/api/transcriptions?meeting_id=${widget.meetingId}'),
          headers: {'X-API-Key': AppConfig.apiKey},
        );
        
        if (transResponse.statusCode == 200) {
          final transData = jsonDecode(transResponse.body);
          List transcriptions = [];
          
          if (transData is List) {
            transcriptions = transData;
          } else if (transData['data'] is List) {
            transcriptions = transData['data'];
          }
          
          if (transcriptions.isNotEmpty) {
            transcriptionId = transcriptions.first['id'] ?? transcriptions.first['_id'];
          }
        }
      }

      if (transcriptionId == null) {
        throw Exception('ไม่พบข้อมูลการถอดเสียง กรุณารอให้การถอดเสียงเสร็จสมบูรณ์ก่อน');
      }

      // Call API to update speaker names
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/api/transcriptions/$transcriptionId/speakers'),
        headers: {
          'X-API-Key': AppConfig.apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'speaker_mapping': speakerMapping}),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('บันทึกชื่อผู้พูดสำเร็จ')),
          );
          setState(() => _isEditing = false);
          widget.onSaved(); // Reload meeting data
        }
      } else {
        throw Exception('Failed to update speakers: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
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
    return DateFormat('d MMMM yyyy HH:mm', 'th').format(date);
  }
  
  String _getLanguageName(String? code) {
    switch (code) {
      case 'th': return 'ไทย';
      case 'en': return 'English';
      case 'ja': return '日本語';
      default: return code ?? 'ไทย';
    }
  }
  
  String _getStatus(String? status) {
    switch (status) {
      case 'pending': return 'รอดำเนินการ';
      case 'transcribing': return 'กำลังถอดเสียง';
      case 'completed': return 'เสร็จสิ้น';
      case 'failed': return 'ล้มเหลว';
      default: return status ?? 'ไม่ทราบ';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _DetailSection(
          title: 'ข้อมูลการประชุม',
          children: [
            _DetailItem(label: 'ชื่อ', value: widget.meeting?['title'] ?? 'ไม่ระบุ'),
            _DetailItem(label: 'วันที่สร้าง', value: _formatDate(widget.meeting?['created_at'])),
            _DetailItem(label: 'สถานะ', value: _getStatus(widget.meeting?['status'])),
            if (widget.meeting?['description'] != null && widget.meeting!['description'].toString().isNotEmpty)
              _DetailItem(label: 'รายละเอียด', value: widget.meeting!['description']),
          ],
        ),
        
        const SizedBox(height: 24),
        
        if (widget.speakers.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ผู้เข้าร่วม',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              if (!_isEditing)
                TextButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('แก้ไข'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border.withOpacity(0.3)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (var i = 0; i < widget.speakers.length; i++) ...[
                  if (i > 0) const Divider(height: 24),
                  _EditableSpeakerItem(
                    speaker: widget.speakers[i].toString(),
                    controller: _speakerControllers[widget.speakers[i].toString()]!,
                    isEditing: _isEditing,
                  ),
                ],
              ],
            ),
          ),
          
          if (_isEditing) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () {
                      _initControllers(); // Reset
                      setState(() => _isEditing = false);
                    },
                    child: const Text('ยกเลิก'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveSpeakerNames,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('บันทึก'),
                  ),
                ),
              ],
            ),
          ],
          
          const SizedBox(height: 24),
        ],
        
        _DetailSection(
          title: 'การถอดเสียง',
          children: [
            _DetailItem(label: 'ภาษา', value: _getLanguageName(widget.meeting?['language'])),
            _DetailItem(label: 'แยกผู้พูด', value: widget.meeting?['enable_diarization'] == true ? 'เปิดใช้งาน' : 'ปิด'),
            _DetailItem(label: 'จำนวนผู้พูด', value: '${widget.speakers.length} คน'),
            _DetailItem(label: 'จำนวนข้อความ', value: '${widget.segments.length} ข้อความ'),
          ],
        ),
      ],
    );
  }
}

class _EditableSpeakerItem extends StatelessWidget {
  final String speaker;
  final TextEditingController controller;
  final bool isEditing;

  const _EditableSpeakerItem({
    required this.speaker,
    required this.controller,
    required this.isEditing,
  });

  @override
  Widget build(BuildContext context) {
    final speakerIndex = int.tryParse(speaker.replaceAll('SPEAKER_', '')) ?? 0;
    
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppTheme.getSpeakerColor(speakerIndex),
          child: Text(
            '${speakerIndex + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: isEditing
              ? TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'ชื่อผู้พูด',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textPrimary,
                  ),
                )
              : Text(
                  controller.text,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
        ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border.withOpacity(0.3)),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _DetailItem extends StatelessWidget {
  final String label;
  final String value;

  const _DetailItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppTheme.textSecondary)),
          Flexible(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantItem extends StatelessWidget {
  final String name;
  final int speakerIndex;

  const _ParticipantItem({required this.name, required this.speakerIndex});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.getSpeakerColor(speakerIndex),
            child: Text(
              '${speakerIndex + 1}',
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Text(name, style: TextStyle(color: AppTheme.textPrimary)),
        ],
      ),
    );
  }
}
