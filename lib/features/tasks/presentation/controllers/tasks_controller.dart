import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/student_task.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/notification_service.dart';

class TasksController extends AsyncNotifier<List<StudentTask>> {
  @override
  FutureOr<List<StudentTask>> build() async {
    return _loadTasks();
  }

  Future<List<StudentTask>> _loadTasks() async {
    final repository = ref.read(tasksRepositoryProvider);
    return await repository.getTasks();
  }

  Future<void> saveTask(StudentTask task) async {
    try {
      final repository = ref.read(tasksRepositoryProvider);
      await repository.saveTask(task);

      // Schedule task reminders (24h and 1h prior)
      await NotificationService().scheduleTaskReminders(task);

      state = await AsyncValue.guard(() => _loadTasks());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      final repository = ref.read(tasksRepositoryProvider);
      await repository.deleteTask(id);

      // Cancel task reminders
      await NotificationService().cancelTaskReminders(id);

      state = await AsyncValue.guard(() => _loadTasks());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggleTaskCompletion(StudentTask task) async {
    final updatedTask = task.copyWith(isCompleted: !task.isCompleted);
    try {
      final repository = ref.read(tasksRepositoryProvider);
      await repository.saveTask(updatedTask);

      if (updatedTask.isCompleted) {
        // Cancel reminders if completed
        await NotificationService().cancelTaskReminders(task.id);
      } else {
        // Reschedule reminders if marked incomplete
        await NotificationService().scheduleTaskReminders(updatedTask);
      }

      state = await AsyncValue.guard(() => _loadTasks());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Provider for UI widgets
final tasksControllerProvider =
    AsyncNotifierProvider<TasksController, List<StudentTask>>(() {
  return TasksController();
});

// Exposes helper provider to fetch tasks specifically for a courseCode
final courseTasksProvider = FutureProvider.family<List<StudentTask>, String>((ref, courseCode) async {
  final repository = ref.read(tasksRepositoryProvider);
  return await repository.getTasksForCourse(courseCode);
});
