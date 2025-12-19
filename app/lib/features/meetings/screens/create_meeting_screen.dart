import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../core/config.dart';
import '../../auth/providers/auth_provider.dart';

/// Create Meeting Screen
/// 
/// Upload audio/video for transcription

class CreateMeetingScreen extends StatefulWidget {
  const CreateMeetingScreen({super.key});

  @override
  State<CreateMeetingScreen> createState() => _CreateMeetingScreenState();
}

class _CreateMeetingScreenState extends State<CreateMeetingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  PlatformFile? _selectedFile;
  String _selectedLanguage = 'th';
  bool _enableDiarization = true;
  bool _isUploading = false;
  double _uploadProgress = 0;
  String? _statusMessage;
  
  final _languages = [
    {'code': 'th', 'name': 'ไทย'},
    {'code': 'en', 'name': 'English'},
    {'code': 'ja', 'name': '日本語'},
    {'code': 'zh', 'name': '中文'},
  ];
  
  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
  
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConfig.transcribableExtensions,
        withData: true, // Important for web - get file bytes
      );
      
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        
        // Validate file size (max 500MB)
        if (file.size > 500 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ไฟล์ใหญ่เกินไป (สูงสุด 500MB)')),
            );
          }
          return;
        }
        
        setState(() {
          _selectedFile = file;
          
          // Auto-fill title if empty
          if (_titleController.text.isEmpty) {
            _titleController.text = file.name
                .replaceAll(RegExp(r'\.[^.]+$'), '')
                .replaceAll('_', ' ');
          }
        });
      }
    } catch (e) {
      debugPrint('File picker error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาดในการเลือกไฟล์: $e')),
        );
      }
    }
  }
  
  Future<void> _createMeeting() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกไฟล์เสียงหรือวิดีโอ')),
      );
      return;
    }
    
    // Validate file has bytes (required for web)
    if (_selectedFile!.bytes == null && kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่สามารถอ่านไฟล์ได้ กรุณาลองใหม่')),
      );
      return;
    }
    
    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
      _statusMessage = 'กำลังเตรียมอัปโหลด...';
    });
    
    try {
      final authProvider = context.read<AuthProvider>();
      final jam = authProvider.jam;
      
      if (jam == null) {
        throw Exception('ไม่ได้เข้าสู่ระบบ');
      }
      
      // Get file bytes
      final bytes = _selectedFile!.bytes;
      final fileName = _selectedFile!.name;
      
      if (bytes == null) {
        throw Exception('ไม่สามารถอ่านข้อมูลไฟล์ได้');
      }
      
      final projectId = AppConfig.projectId ?? AppConfig.defaultProjectId;
      jam.setProject(projectId);
      
      // Step 1: Create meeting record first (status: pending)
      setState(() {
        _uploadProgress = 0.1;
        _statusMessage = 'กำลังสร้างการประชุม...';
      });
      
      final meetingData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'file_name': fileName,
        'language': _selectedLanguage,
        'enable_diarization': _enableDiarization,
        'status': 'pending',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };
      
      final meetingResult = await jam.db.create('meetings', meetingData, projectId: projectId);
      debugPrint('Meeting created: $meetingResult');
      
      final meetingId = meetingResult['id'] ?? meetingResult['_id'];
      
      // Step 2: Send file for transcription using new SDK
      // This uploads file and queues transcription in one step!
      setState(() {
        _uploadProgress = 0.2;
        _statusMessage = 'กำลังอัปโหลดและถอดเสียง...';
      });
      
      try {
        // Use SDK transcribeAsyncFromBytes - combined upload + transcription
        final transcribeResult = await jam.transcription.transcribeAsyncFromBytes(
          bytes,
          fileName,
          projectId: projectId,
          language: _selectedLanguage,
          diarize: _enableDiarization,
          meetingId: meetingId,
        );
        
        debugPrint('Transcription queued: $transcribeResult');
        
        // Update meeting with job_id and status
        final jobId = transcribeResult['job_id'];
        final fileUrl = transcribeResult['file_url'] ?? transcribeResult['url'];
        
        final updateData = <String, dynamic>{
          'status': 'transcribing',
        };
        if (jobId != null) updateData['job_id'] = jobId;
        if (fileUrl != null) updateData['file_url'] = fileUrl;
        
        await jam.db.update('meetings', meetingId, updateData, projectId: projectId);
        
        setState(() {
          _uploadProgress = 1.0;
          _statusMessage = 'อัปโหลดสำเร็จ!';
        });
        
      } catch (e) {
        debugPrint('Transcription error: $e');
        
        // Update meeting status to failed
        await jam.db.update('meetings', meetingId, {
          'status': 'failed',
          'error': e.toString(),
        }, projectId: projectId);
        
        throw Exception('ไม่สามารถส่งถอดเสียงได้: $e');
      }
      
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (mounted) {
        if (meetingId != null) {
          context.go('/meetings/$meetingId');
        } else {
          context.go('/meetings');
        }
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: ${e.toString()}'),
            backgroundColor: AppTheme.error,
          ),
        );
        setState(() => _statusMessage = 'เกิดข้อผิดพลาด');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('สร้างการประชุมใหม่'),
        backgroundColor: AppTheme.background,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // File Upload Area
            GestureDetector(
              onTap: _isUploading ? null : _pickFile,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _selectedFile != null
                        ? AppTheme.primaryColor
                        : AppTheme.border.withValues(alpha: 0.5),
                    width: _selectedFile != null ? 2 : 1,
                  ),
                ),
                child: _selectedFile != null
                    ? _buildFileSelected()
                    : _buildFileEmpty(),
              ),
            ).animate().fadeIn(duration: 300.ms),
            
            const SizedBox(height: 24),
            
            // Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'ชื่อการประชุม *',
                hintText: 'เช่น ประชุมทีม DCT ครั้งที่ 1',
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'กรุณาใส่ชื่อการประชุม';
                }
                return null;
              },
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
            
            const SizedBox(height: 16),
            
            // Description
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'รายละเอียด (ไม่บังคับ)',
                hintText: 'บันทึกเพิ่มเติมเกี่ยวกับการประชุม...',
                alignLabelWithHint: true,
              ),
            ).animate().fadeIn(delay: 150.ms, duration: 300.ms),
            
            const SizedBox(height: 24),
            
            // Settings
            Text(
              'การตั้งค่าการถอดเสียง',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
            
            const SizedBox(height: 12),
            
            // Language
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ภาษา',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _languages.map((lang) {
                      final isSelected = _selectedLanguage == lang['code'];
                      return ChoiceChip(
                        label: Text(lang['name']!),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedLanguage = lang['code']!);
                          }
                        },
                        selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                        labelStyle: TextStyle(
                          color: isSelected ? AppTheme.primaryColor : AppTheme.textSecondary,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 250.ms, duration: 300.ms),
            
            const SizedBox(height: 12),
            
            // Diarization
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border.withValues(alpha: 0.3)),
              ),
              child: SwitchListTile(
                title: const Text('แยกผู้พูด (Speaker Diarization)'),
                subtitle: Text(
                  'ระบุว่าใครพูดในแต่ละช่วง',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                value: _enableDiarization,
                onChanged: (value) {
                  setState(() => _enableDiarization = value);
                },
                activeColor: AppTheme.primaryColor,
              ),
            ).animate().fadeIn(delay: 300.ms, duration: 300.ms),
            
            const SizedBox(height: 32),
            
            // Upload Progress
            if (_isUploading) ...[
              Column(
                children: [
                  LinearProgressIndicator(
                    value: _uploadProgress,
                    backgroundColor: AppTheme.surfaceLight,
                    valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _statusMessage ?? 'กำลังอัพโหลด...',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            
            // Create Button
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isUploading ? null : _createMeeting,
                child: _isUploading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('เริ่มถอดเสียง'),
              ),
            ).animate().fadeIn(delay: 350.ms, duration: 300.ms),
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFileEmpty() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.upload_file,
            size: 40,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'เลือกไฟล์เสียงหรือวิดีโอ',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'รองรับ MP3, WAV, MP4, MOV และอื่นๆ',
          style: TextStyle(
            fontSize: 14,
            color: AppTheme.textMuted,
          ),
        ),
      ],
    );
  }
  
  Widget _buildFileSelected() {
    final extension = _selectedFile?.name.split('.').last.toLowerCase() ?? '';
    final isVideo = AppConfig.videoExtensions.contains(extension);
    final fileSize = _selectedFile?.size ?? 0;
    final fileSizeStr = _formatFileSize(fileSize);
    
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isVideo 
                  ? AppTheme.accentOrange.withValues(alpha: 0.1)
                  : AppTheme.secondaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isVideo ? Icons.video_file : Icons.audio_file,
              size: 32,
              color: isVideo ? AppTheme.accentOrange : AppTheme.secondaryColor,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedFile?.name ?? 'Unknown',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${isVideo ? 'วิดีโอ' : 'เสียง'} • $fileSizeStr',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedFile = null;
              });
            },
            icon: Icon(Icons.close, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
  
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
