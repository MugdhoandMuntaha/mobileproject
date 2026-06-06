import '../../domain/entities/student_task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../datasources/tasks_local_data_source.dart';
import '../models/student_task_model.dart';

class TasksRepositoryImpl implements TasksRepository {
  final TasksLocalDataSource _localDataSource;

  TasksRepositoryImpl(this._localDataSource);

  @override
  Future<List<StudentTask>> getTasks() async {
    return await _localDataSource.getTasks();
  }

  @override
  Future<void> saveTask(StudentTask task) async {
    await _localDataSource.saveTask(StudentTaskModel.fromEntity(task));
  }

  @override
  Future<void> deleteTask(String id) async {
    await _localDataSource.deleteTask(id);
  }

  @override
  Future<List<StudentTask>> getTasksForCourse(String courseCode) async {
    return await _localDataSource.getTasksForCourse(courseCode);
  }
}
