import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme.dart';
import '../../../core/config.dart';

/// Transcription Screen
/// 
/// Full-screen transcription viewer with audio player

class TranscriptionScreen extends StatefulWidget {
  final String meetingId;
  
  const TranscriptionScreen({super.key, required this.meetingId});

  @override
  State<TranscriptionScreen> createState() => _TranscriptionScreenState();
}

class _TranscriptionScreenState extends State<TranscriptionScreen> {
  bool _isPlaying = false;
  double _currentPosition = 0;
  double _totalDuration = 2700; // 45 minutes in seconds
  int? _selectedSegmentIndex;
  
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _meeting;
  List<_TranscriptSegment> _segments = [];
  
  @override
  void initState() {
    super.initState();
    _loadTranscription();
  }
  
  Future<void> _loadTranscription() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // 1. Load meeting data
      final meetingResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/meetings/${widget.meetingId}'),
        headers: {
          'X-API-Key': AppConfig.apiKey,
        },
      );
      
      if (meetingResponse.statusCode != 200) {
        throw Exception('Failed to load meeting');
      }
      
      final meetingData = jsonDecode(meetingResponse.body);
      _meeting = meetingData['data'] ?? meetingData;
      
      // 2. Try to load transcription from transcriptions collection
      final transcriptionResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/db/transcriptions?meeting_id=${widget.meetingId}'),
        headers: {
          'X-API-Key': AppConfig.apiKey,
        },
      );
      
      List<dynamic> segments = [];
      
      if (transcriptionResponse.statusCode == 200) {
        final transcriptionData = jsonDecode(transcriptionResponse.body);
        final transcriptions = transcriptionData['data'] as List? ?? [];
        
        if (transcriptions.isNotEmpty) {
          final latestTranscription = transcriptions.first;
          final data = latestTranscription['data'] ?? latestTranscription;
          segments = data['segments'] as List? ?? [];
          
          // Update duration if available
          if (data['duration'] != null) {
            _totalDuration = (data['duration'] as num).toDouble();
          }
        }
      }
      
      // 3. Also check if segments are directly in meeting data
      if (segments.isEmpty && _meeting?['segments'] != null) {
        segments = _meeting!['segments'] as List;
      }
      
      // Parse segments
      _segments = segments.map((s) {
        return _TranscriptSegment(
          speaker: s['speaker'] ?? 'SPEAKER_00',
          text: s['text'] ?? '',
          start: (s['start'] as num?)?.toDouble() ?? 0,
          end: (s['end'] as num?)?.toDouble() ?? 0,
        );
      }).toList();
      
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
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.background,
          title: const Text('ถอดเสียง'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.background,
          title: const Text('ถอดเสียง'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: AppTheme.error),
              const SizedBox(height: 16),
              Text('เกิดข้อผิดพลาด', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Text(_errorMessage!, style: TextStyle(color: AppTheme.textMuted)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadTranscription,
                child: const Text('ลองใหม่'),
              ),
            ],
          ),
        ),
      );
    }
    
    if (_segments.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.background,
          title: const Text('ถอดเสียง'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.hourglass_empty, size: 64, color: AppTheme.primaryColor),
              const SizedBox(height: 16),
              Text('กำลังถอดเสียง...', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Text('กรุณารอสักครู่', style: TextStyle(color: AppTheme.textMuted)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadTranscription,
                child: const Text('รีเฟรช'),
              ),
            ],
          ),
        ),
      );
    }
    
    // Get unique speakers
    final speakerSet = _segments.map((s) => s.speaker).toSet().toList();
    speakerSet.sort();
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Text('ถอดเสียง'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: Search in transcription
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              // Handle menu actions
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'copy',
                child: ListTile(
                  leading: Icon(Icons.copy),
                  title: Text('คัดลอกทั้งหมด'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export_txt',
                child: ListTile(
                  leading: Icon(Icons.text_snippet),
                  title: Text('ส่งออก TXT'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export_srt',
                child: ListTile(
                  leading: Icon(Icons.subtitles),
                  title: Text('ส่งออก SRT'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export_pdf',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf),
                  title: Text('ส่งออก PDF'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Speaker Legend
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: speakerSet.asMap().entries.map((entry) {
                  final index = entry.key;
                  final speaker = entry.value;
                  final speakerNum = int.tryParse(speaker.replaceAll('SPEAKER_', '')) ?? index;
                  return _SpeakerChip(
                    speakerIndex: speakerNum,
                    name: 'ผู้พูด ${speakerNum + 1}',
                    isEditable: true,
                  );
                }).toList(),
              ),
            ),
          ),
          
          const Divider(height: 1),
          
          // Transcription content
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _segments.length,
              itemBuilder: (context, index) {
                final segment = _segments[index];
                final speakerIndex = int.tryParse(
                  segment.speaker.replaceAll('SPEAKER_', '')
                ) ?? 0;
                final isSelected = _selectedSegmentIndex == index;
                
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedSegmentIndex = index;
                      _currentPosition = segment.start;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? AppTheme.primaryColor.withOpacity(0.1)
                          : AppTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected 
                            ? AppTheme.primaryColor 
                            : AppTheme.border.withOpacity(0.3),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppTheme.getSpeakerColor(speakerIndex),
                              child: Text(
                                '${speakerIndex + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ผู้พูด ${speakerIndex + 1}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.getSpeakerColor(speakerIndex),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _formatTime(segment.start),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.play_circle_fill,
                                size: 18,
                                color: AppTheme.primaryColor,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          segment.text,
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.textPrimary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate()
                  .fadeIn(delay: Duration(milliseconds: 50 * index))
                  .slideX(begin: 0.02);
              },
            ),
          ),
          
          // Audio Player
          _buildAudioPlayer(),
        ],
      ),
    );
  }
  
  Widget _buildAudioPlayer() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: AppTheme.border.withOpacity(0.3)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress bar
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                value: _currentPosition,
                min: 0,
                max: _totalDuration,
                activeColor: AppTheme.primaryColor,
                inactiveColor: AppTheme.surfaceLight,
                onChanged: (value) {
                  setState(() => _currentPosition = value);
                },
              ),
            ),
            
            // Time labels
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatTime(_currentPosition),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  Text(
                    _formatTime(_totalDuration),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Rewind 10s
                IconButton(
                  icon: const Icon(Icons.replay_10),
                  iconSize: 32,
                  color: AppTheme.textSecondary,
                  onPressed: () {
                    setState(() {
                      _currentPosition = (_currentPosition - 10).clamp(0, _totalDuration);
                    });
                  },
                ),
                
                const SizedBox(width: 16),
                
                // Play/Pause
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.glowShadow,
                  ),
                  child: IconButton(
                    icon: Icon(
                      _isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                    iconSize: 36,
                    color: Colors.white,
                    onPressed: () {
                      setState(() => _isPlaying = !_isPlaying);
                    },
                  ),
                ),
                
                const SizedBox(width: 16),
                
                // Forward 10s
                IconButton(
                  icon: const Icon(Icons.forward_10),
                  iconSize: 32,
                  color: AppTheme.textSecondary,
                  onPressed: () {
                    setState(() {
                      _currentPosition = (_currentPosition + 10).clamp(0, _totalDuration);
                    });
                  },
                ),
                
                const SizedBox(width: 24),
                
                // Playback speed
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '1.0x',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  String _formatTime(double seconds) {
    final mins = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

class _TranscriptSegment {
  final String speaker;
  final String text;
  final double start;
  final double end;

  _TranscriptSegment({
    required this.speaker,
    required this.text,
    required this.start,
    required this.end,
  });
}

class _SpeakerChip extends StatelessWidget {
  final int speakerIndex;
  final String name;
  final bool isEditable;

  const _SpeakerChip({
    required this.speakerIndex,
    required this.name,
    this.isEditable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.getSpeakerColor(speakerIndex).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.getSpeakerColor(speakerIndex).withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: AppTheme.getSpeakerColor(speakerIndex),
            child: Text(
              '${speakerIndex + 1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppTheme.getSpeakerColor(speakerIndex),
            ),
          ),
          if (isEditable) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.edit,
              size: 14,
              color: AppTheme.getSpeakerColor(speakerIndex),
            ),
          ],
        ],
      ),
    );
  }
}
