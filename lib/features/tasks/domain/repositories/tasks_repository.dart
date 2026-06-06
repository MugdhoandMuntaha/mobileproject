import '../entities/student_task.dart';

abstract class TasksRepository {
  Future<List<StudentTask>> getTasks();
  Future<void> saveTask(StudentTask task);
  Future<void> deleteTask(String id);
  Future<List<StudentTask>> getTasksForCourse(String courseCode);
}
