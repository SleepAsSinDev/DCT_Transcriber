import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';

/// File Detail Screen
/// 
/// Preview and manage a single file

class FileDetailScreen extends StatelessWidget {
  final String fileId;
  
  const FileDetailScreen({super.key, required this.fileId});

  @override
  Widget build(BuildContext context) {
    // Mock file data
    final file = _MockFileDetail(
      name: 'presentation.pdf',
      type: 'document',
      size: '2.4 MB',
      uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
      meetingTitle: 'ประชุมทีม DCT ครั้งที่ 1',
    );
    
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Text(
          file.name,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              // TODO: Download file
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('กำลังดาวน์โหลด...')),
              );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') {
                _confirmDelete(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit),
                  title: Text('เปลี่ยนชื่อ'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'move',
                child: ListTile(
                  leading: Icon(Icons.folder),
                  title: Text('ย้าย'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete, color: AppTheme.error),
                  title: Text('ลบ', style: TextStyle(color: AppTheme.error)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Preview area
          Expanded(
            child: Container(
              color: AppTheme.surface,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        _getTypeIcon(file.type),
                        size: 60,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      file.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      file.size,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        // TODO: Open file
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('เปิดไฟล์'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // File info
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.background,
              border: Border(
                top: BorderSide(color: AppTheme.border.withOpacity(0.3)),
              ),
            ),
            child: Column(
              children: [
                _InfoRow(label: 'ชื่อไฟล์', value: file.name),
                _InfoRow(label: 'ประเภท', value: _getTypeText(file.type)),
                _InfoRow(label: 'ขนาด', value: file.size),
                _InfoRow(label: 'อัพโหลดเมื่อ', value: _formatDate(file.uploadedAt)),
                _InfoRow(
                  label: 'การประชุม',
                  value: file.meetingTitle,
                  isLink: true,
                  onTap: () => context.go('/meetings/1'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'image': return Icons.image;
      case 'document': return Icons.description;
      case 'audio': return Icons.audio_file;
      case 'video': return Icons.video_file;
      default: return Icons.insert_drive_file;
    }
  }
  
  String _getTypeText(String type) {
    switch (type) {
      case 'image': return 'รูปภาพ';
      case 'document': return 'เอกสาร';
      case 'audio': return 'เสียง';
      case 'video': return 'วิดีโอ';
      default: return 'อื่นๆ';
    }
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  
  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('ยืนยันการลบ'),
        content: const Text('คุณต้องการลบไฟล์นี้หรือไม่? การดำเนินการนี้ไม่สามารถย้อนกลับได้'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/files');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('ลบไฟล์เรียบร้อยแล้ว')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
  }
}

class _MockFileDetail {
  final String name;
  final String type;
  final String size;
  final DateTime uploadedAt;
  final String meetingTitle;

  _MockFileDetail({
    required this.name,
    required this.type,
    required this.size,
    required this.uploadedAt,
    required this.meetingTitle,
  });
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLink;
  final VoidCallback? onTap;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isLink = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          GestureDetector(
            onTap: isLink ? onTap : null,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: isLink ? AppTheme.primaryColor : AppTheme.textPrimary,
                decoration: isLink ? TextDecoration.underline : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
