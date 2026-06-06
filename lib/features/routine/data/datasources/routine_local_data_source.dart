import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/class_session_model.dart';

class RoutineLocalDataSource {
  final SupabaseClient _client = Supabase.instance.client;

  String get _userId => _client.auth.currentUser?.id ?? 'mock-user-123';

  Future<List<ClassSessionModel>> getRoutine() async {
    final List<dynamic> response = await _client
        .from('routine_schedule')
        .select()
        .eq('userId', _userId);
        
    return response.map((json) => ClassSessionModel.fromMap(json as Map<String, dynamic>)).toList();
  }

  Future<void> saveClassSession(ClassSessionModel session) async {
    final map = session.toMap();
    map['userId'] = _userId;
    await _client.from('routine_schedule').upsert(map);
  }

  Future<void> deleteClassSession(String id) async {
    await _client
        .from('routine_schedule')
        .delete()
        .eq('id', id)
        .eq('userId', _userId);
  }
}
