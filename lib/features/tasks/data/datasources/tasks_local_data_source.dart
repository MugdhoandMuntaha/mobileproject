import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/student_task_model.dart';

class TasksLocalDataSource {
  final SupabaseClient _client = Supabase.instance.client;

  String get _userId => _client.auth.currentUser?.id ?? 'mock-user-123';

  Future<List<StudentTaskModel>> getTasks() async {
    final List<dynamic> response = await _client
        .from('student_tasks')
        .select()
        .eq('userId', _userId)
        .order('deadline', ascending: true);
    
    return response.map((json) => StudentTaskModel.fromMap(json as Map<String, dynamic>)).toList();
  }

  Future<void> saveTask(StudentTaskModel task) async {
    final map = task.toMap();
    map['userId'] = _userId;
    await _client.from('student_tasks').upsert(map);
  }

  Future<void> deleteTask(String id) async {
    await _client
        .from('student_tasks')
        .delete()
        .eq('id', id)
        .eq('userId', _userId);
  }

  Future<List<StudentTaskModel>> getTasksForCourse(String courseCode) async {
    final List<dynamic> response = await _client
        .from('student_tasks')
        .select()
        .eq('userId', _userId)
        .eq('courseCode', courseCode)
        .order('deadline', ascending: true);
        
    return response.map((json) => StudentTaskModel.fromMap(json as Map<String, dynamic>)).toList();
  }
}
