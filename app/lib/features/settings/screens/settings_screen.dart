import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../core/config.dart';
import '../../auth/providers/auth_provider.dart';

/// Settings Screen
/// 
/// App settings and user preferences

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedLanguage = 'th';
  bool _enableDiarization = true;
  bool _autoDownload = false;
  bool _darkMode = true;
  
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;
    
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Text('ตั้งค่า'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Section
          _buildSection(
            title: 'บัญชี',
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor,
                  child: Text(
                    user?.username?.isNotEmpty == true 
                        ? user!.username![0].toUpperCase()
                        : user?.email?.isNotEmpty == true
                            ? user!.email![0].toUpperCase()
                            : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  user?.username ?? 'ผู้ใช้งาน',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                subtitle: Text(user?.email ?? 'Not logged in'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _showEditProfileDialog(context, user);
                },
              ),
              if (user != null) ...[
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.verified_user, color: AppTheme.success),
                  title: const Text('บทบาท'),
                  subtitle: Text(
                    _getRoleName(user.role),
                    style: TextStyle(color: AppTheme.success),
                  ),
                ),
              ],
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Transcription Settings
          _buildSection(
            title: 'การถอดเสียง',
            children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: const Text('ภาษาเริ่มต้น'),
                subtitle: Text(_getLanguageName(_selectedLanguage)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showLanguageDialog(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.people),
                title: const Text('แยกผู้พูด'),
                subtitle: const Text('เปิดใช้ Speaker Diarization'),
                value: _enableDiarization,
                onChanged: (value) {
                  setState(() => _enableDiarization = value);
                },
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.5),
                inactiveTrackColor: AppTheme.surfaceLight,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Storage Settings
          _buildSection(
            title: 'ที่เก็บข้อมูล',
            children: [
              ListTile(
                leading: const Icon(Icons.cloud),
                title: const Text('พื้นที่ใช้งาน'),
                subtitle: const Text('2.4 GB / 10 GB'),
                trailing: TextButton(
                  onPressed: () {
                    // TODO: Manage storage
                  },
                  child: const Text('จัดการ'),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.download),
                title: const Text('ดาวน์โหลดอัตโนมัติ'),
                subtitle: const Text('ดาวน์โหลดไฟล์เมื่อเชื่อมต่อ WiFi'),
                value: _autoDownload,
                onChanged: (value) {
                  setState(() => _autoDownload = value);
                },
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.5),
                inactiveTrackColor: AppTheme.surfaceLight,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Appearance
          _buildSection(
            title: 'การแสดงผล',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode),
                title: const Text('โหมดมืด'),
                value: _darkMode,
                onChanged: (value) {
                  setState(() => _darkMode = value);
                  // TODO: Apply theme
                },
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.5),
                inactiveTrackColor: AppTheme.surfaceLight,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Connection Info
          _buildSection(
            title: 'การเชื่อมต่อ',
            children: [
              ListTile(
                leading: const Icon(Icons.dns),
                title: const Text('เซิร์ฟเวอร์'),
                subtitle: Text(AppConfig.apiBaseUrl),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.folder_special),
                title: const Text('โปรเจค'),
                subtitle: Text(
                  AppConfig.projectId ?? AppConfig.defaultProjectId,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // About
          _buildSection(
            title: 'เกี่ยวกับ',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('เวอร์ชัน'),
                subtitle: Text(AppConfig.appVersion),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.policy_outlined),
                title: const Text('นโยบายความเป็นส่วนตัว'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () {
                  // TODO: Open privacy policy
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('ข้อกำหนดการใช้งาน'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () {
                  // TODO: Open terms
                },
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Logout
          if (authProvider.isAuthenticated)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: Icon(Icons.logout, color: AppTheme.error),
                label: Text(
                  'ออกจากระบบ',
                  style: TextStyle(color: AppTheme.error),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppTheme.error),
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ),
          
          const SizedBox(height: 32),
        ],
      ),
    );
  }
  
  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border.withValues(alpha: 0.3)),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
  
  String _getLanguageName(String code) {
    switch (code) {
      case 'th': return 'ไทย';
      case 'en': return 'English';
      case 'ja': return '日本語';
      case 'zh': return '中文';
      default: return code;
    }
  }
  
  String _getRoleName(String? role) {
    switch (role) {
      case 'admin': return 'ผู้ดูแลระบบ';
      case 'moderator': return 'ผู้ดูแล';
      case 'user': return 'ผู้ใช้งาน';
      default: return role ?? 'ผู้ใช้งาน';
    }
  }
  
  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('เลือกภาษาเริ่มต้น'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption('th', 'ไทย 🇹🇭'),
            _buildLanguageOption('en', 'English 🇺🇸'),
            _buildLanguageOption('ja', '日本語 🇯🇵'),
            _buildLanguageOption('zh', '中文 🇨🇳'),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLanguageOption(String code, String name) {
    final isSelected = _selectedLanguage == code;
    return ListTile(
      title: Text(name),
      trailing: isSelected 
          ? Icon(Icons.check, color: AppTheme.primaryColor)
          : null,
      onTap: () {
        setState(() => _selectedLanguage = code);
        Navigator.pop(context);
      },
    );
  }
  
  void _showEditProfileDialog(BuildContext context, dynamic user) {
    final usernameController = TextEditingController(text: user?.username ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('แก้ไขโปรไฟล์'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: usernameController,
              decoration: const InputDecoration(
                labelText: 'ชื่อผู้ใช้',
                hintText: 'ชื่อที่ต้องการแสดง',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () async {
              final authProvider = context.read<AuthProvider>();
              final success = await authProvider.updateProfile(
                username: usernameController.text.trim(),
              );
              if (success && context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('อัปเดตโปรไฟล์สำเร็จ'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
  }
  
  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('ออกจากระบบ'),
        content: const Text('คุณต้องการออกจากระบบหรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AuthProvider>().logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('ออกจากระบบ'),
          ),
        ],
      ),
    );
  }
}
