import 'package:jam_server_sdk/jam.dart';
import 'jam_service.dart';
import '../features/meetings/models/meeting.dart';

/// Meeting Service
/// 
/// Handles meeting CRUD operations with Jam Server

class MeetingService {
  final JamService _jamService = JamService.instance;
  
  Jam get _jam => _jamService.jam;
  String get _projectId => _jamService.projectId ?? '';
  
  /// Create a new meeting
  Future<Meeting> create({
    required String title,
    String? description,
    List<String>? participants,
    DateTime? scheduledDate,
  }) async {
    final data = {
      'title': title,
      'description': description ?? '',
      'participants': participants ?? [],
      'scheduled_date': scheduledDate?.toIso8601String(),
      'status': 'draft',
      'created_at': DateTime.now().toIso8601String(),
    };
    
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('meetings').add(data);
    return Meeting.fromJson(result);
  }
  
  /// Get all meetings
  Future<List<Meeting>> getAll({
    int page = 1,
    int limit = 20,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final filters = <String, dynamic>{};
    if (status != null) filters['status'] = status;
    if (dateFrom != null) filters['created_at_gte'] = dateFrom.toIso8601String();
    if (dateTo != null) filters['created_at_lte'] = dateTo.toIso8601String();
    
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('meetings').list(
      page: page,
      limit: limit,
      sort: 'created_at:desc',
      filters: filters.isNotEmpty ? filters : null,
    );
    
    final data = result['data'] as List? ?? [];
    return data.map((e) => Meeting.fromJson(e)).toList();
  }
  
  /// Get meeting by ID
  Future<Meeting> getById(String id) async {
    _jam.setProject(_projectId);
    final result = await _jam.db.collection('meetings').get(id);
    return Meeting.fromJson(result);
  }
  
  /// Update meeting
  Future<Meeting> update(String id, Map<String, dynamic> data) async {
    _jam.setProject(_projectId);
    data['updated_at'] = DateTime.now().toIso8601String();
    final result = await _jam.db.collection('meetings').update(id, data);
    return Meeting.fromJson(result);
  }
  
  /// Update meeting status
  Future<Meeting> updateStatus(String id, String status) async {
    return await update(id, {'status': status});
  }
  
  /// Delete meeting
  Future<void> delete(String id) async {
    _jam.setProject(_projectId);
    await _jam.db.collection('meetings').delete(id);
  }
  
  /// Get meetings by date
  Future<Map<String, List<Meeting>>> getGroupedByDate({
    int days = 30,
  }) async {
    final meetings = await getAll(limit: 100);
    
    final grouped = <String, List<Meeting>>{};
    for (final meeting in meetings) {
      final dateKey = _formatDateKey(meeting.createdAt);
      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(meeting);
    }
    
    return grouped;
  }
  
  String _formatDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
  
  /// Get meeting statistics
  Future<Map<String, dynamic>> getStats() async {
    final meetings = await getAll(limit: 1000);
    
    int total = meetings.length;
    int completed = meetings.where((m) => m.status == 'completed').length;
    int inProgress = meetings.where((m) => m.status == 'transcribing').length;
    int draft = meetings.where((m) => m.status == 'draft').length;
    
    double totalDuration = meetings
        .where((m) => m.duration != null)
        .fold(0.0, (sum, m) => sum + m.duration!);
    
    return {
      'total': total,
      'completed': completed,
      'in_progress': inProgress,
      'draft': draft,
      'total_duration_hours': totalDuration / 3600,
    };
  }
}
