import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme.dart';
import '../../../core/config.dart';

/// Files Screen
/// 
/// Browse and manage all uploaded files from API

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  String _selectedCategory = 'all';
  final _searchController = TextEditingController();
  bool _isGridView = true;
  bool _isLoading = true;
  List<Map<String, dynamic>> _files = [];
  
  @override
  void initState() {
    super.initState();
    _loadFiles();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
  
  Future<void> _loadFiles() async {
    setState(() => _isLoading = true);
    
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/storage/files'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        final files = result['files'] as List? ?? result['data'] as List? ?? [];
        
        _files = files.map((f) {
          return {
            'id': f['id'] ?? f['_id'] ?? f['file_id'],
            'name': f['name'] ?? f['filename'] ?? f['file_name'] ?? 'ไม่มีชื่อ',
            'size': f['size'] ?? 0,
            'type': _getFileType(f['name'] ?? f['filename'] ?? ''),
            'url': f['url'] ?? f['file_url'],
            'created_at': f['created_at'] ?? f['uploaded_at'],
          };
        }).toList();
        
        // Sort by created_at descending
        _files.sort((a, b) {
          final aTime = a['created_at'] ?? 0;
          final bTime = b['created_at'] ?? 0;
          if (aTime is int && bTime is int) {
            return bTime.compareTo(aTime);
          }
          return 0;
        });
      }
    } catch (e) {
      debugPrint('Error loading files: $e');
    }
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
  
  String _getFileType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) return 'image';
    if (['pdf', 'doc', 'docx', 'txt', 'xls', 'xlsx'].contains(ext)) return 'document';
    if (['mp3', 'wav', 'm4a', 'aac', 'ogg'].contains(ext)) return 'audio';
    if (['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(ext)) return 'video';
    return 'other';
  }
  
  List<Map<String, dynamic>> get _filteredFiles {
    var filtered = _files;
    
    if (_selectedCategory != 'all') {
      filtered = filtered.where((f) => f['type'] == _selectedCategory).toList();
    }
    
    final query = _searchController.text.toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((f) {
        final name = (f['name'] ?? '').toString().toLowerCase();
        return name.contains(query);
      }).toList();
    }
    
    return filtered;
  }
  
  Future<void> _uploadFile() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('กำลังอัพโหลด ${result.files.length} ไฟล์...')),
      );
      // Note: Actual upload would use chunked upload service
    }
  }
  
  Future<void> _deleteFile(String fileId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('ลบไฟล์', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('คุณต้องการลบไฟล์นี้หรือไม่?', style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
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
        Uri.parse('${AppConfig.apiBaseUrl}/api/storage/files/$fileId'),
        headers: {'X-API-Key': AppConfig.apiKey},
      );
      
      if (response.statusCode == 200 || response.statusCode == 204) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลบไฟล์แล้ว')),
        );
        _loadFiles();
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
              title: const Text('ไฟล์ทั้งหมด'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadFiles,
                ),
                IconButton(
                  icon: Icon(_isGridView ? Icons.list : Icons.grid_view),
                  onPressed: () => setState(() => _isGridView = !_isGridView),
                ),
              ],
            ),
            
            // Search and Filter
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'ค้นหาไฟล์...',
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
                    
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _CategoryChip(
                            icon: Icons.folder,
                            label: 'ทั้งหมด (${_files.length})',
                            isSelected: _selectedCategory == 'all',
                            onTap: () => setState(() => _selectedCategory = 'all'),
                          ),
                          _CategoryChip(
                            icon: Icons.audio_file,
                            label: 'เสียง',
                            isSelected: _selectedCategory == 'audio',
                            onTap: () => setState(() => _selectedCategory = 'audio'),
                          ),
                          _CategoryChip(
                            icon: Icons.video_file,
                            label: 'วิดีโอ',
                            isSelected: _selectedCategory == 'video',
                            onTap: () => setState(() => _selectedCategory = 'video'),
                          ),
                          _CategoryChip(
                            icon: Icons.image,
                            label: 'รูปภาพ',
                            isSelected: _selectedCategory == 'image',
                            onTap: () => setState(() => _selectedCategory = 'image'),
                          ),
                          _CategoryChip(
                            icon: Icons.description,
                            label: 'เอกสาร',
                            isSelected: _selectedCategory == 'document',
                            onTap: () => setState(() => _selectedCategory = 'document'),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
                  ],
                ),
              ),
            ),
            
            // Content
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_filteredFiles.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open, size: 64, color: AppTheme.textMuted),
                      const SizedBox(height: 16),
                      Text('ไม่พบไฟล์', style: TextStyle(fontSize: 18, color: AppTheme.textPrimary)),
                      const SizedBox(height: 8),
                      Text('กดปุ่ม "อัพโหลด" เพื่อเพิ่มไฟล์', style: TextStyle(color: AppTheme.textMuted)),
                    ],
                  ),
                ),
              )
            else if (_isGridView)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.1,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final file = _filteredFiles[index];
                      return _FileGridItem(
                        file: file,
                        onDelete: () => _deleteFile(file['id']),
                      ).animate()
                        .fadeIn(delay: Duration(milliseconds: 50 * (index > 10 ? 10 : index)));
                    },
                    childCount: _filteredFiles.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final file = _filteredFiles[index];
                      return _FileListItem(
                        file: file,
                        onDelete: () => _deleteFile(file['id']),
                      ).animate()
                        .fadeIn(delay: Duration(milliseconds: 50 * (index > 10 ? 10 : index)));
                    },
                    childCount: _filteredFiles.length,
                  ),
                ),
              ),
            
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploadFile,
        icon: const Icon(Icons.upload_file),
        label: const Text('อัพโหลด'),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : AppTheme.border.withOpacity(0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: isSelected ? Colors.white : AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FileGridItem extends StatelessWidget {
  final Map<String, dynamic> file;
  final VoidCallback? onDelete;

  const _FileGridItem({required this.file, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final name = file['name'] ?? 'ไม่มีชื่อ';
    final type = file['type'] ?? 'other';
    final size = _formatSize(file['size']);
    
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {},
          onLongPress: onDelete,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: _getTypeColor(type).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_getTypeIcon(type), size: 32, color: _getTypeColor(type)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(size, style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  String _formatSize(dynamic size) {
    if (size == null) return 'ไม่ทราบ';
    final bytes = size is int ? size : int.tryParse(size.toString()) ?? 0;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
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
  
  Color _getTypeColor(String type) {
    switch (type) {
      case 'image': return AppTheme.accentPink;
      case 'document': return AppTheme.primaryColor;
      case 'audio': return AppTheme.secondaryColor;
      case 'video': return AppTheme.accentOrange;
      default: return AppTheme.textMuted;
    }
  }
}

class _FileListItem extends StatelessWidget {
  final Map<String, dynamic> file;
  final VoidCallback? onDelete;

  const _FileListItem({required this.file, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final name = file['name'] ?? 'ไม่มีชื่อ';
    final type = file['type'] ?? 'other';
    final size = _formatSize(file['size']);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
            color: _getTypeColor(type).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(_getTypeIcon(type), color: _getTypeColor(type)),
        ),
        title: Text(name, style: TextStyle(color: AppTheme.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(size),
        trailing: IconButton(
          icon: Icon(Icons.delete, color: AppTheme.error),
          onPressed: onDelete,
        ),
        onTap: () {},
      ),
    );
  }
  
  String _formatSize(dynamic size) {
    if (size == null) return 'ไม่ทราบ';
    final bytes = size is int ? size : int.tryParse(size.toString()) ?? 0;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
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
  
  Color _getTypeColor(String type) {
    switch (type) {
      case 'image': return AppTheme.accentPink;
      case 'document': return AppTheme.primaryColor;
      case 'audio': return AppTheme.secondaryColor;
      case 'video': return AppTheme.accentOrange;
      default: return AppTheme.textMuted;
    }
  }
}
