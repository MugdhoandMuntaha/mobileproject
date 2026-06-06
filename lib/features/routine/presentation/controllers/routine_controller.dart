import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/class_session.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/notification_service.dart';

class RoutineController extends AsyncNotifier<List<ClassSession>> {
  @override
  FutureOr<List<ClassSession>> build() async {
    return _loadRoutine();
  }

  Future<List<ClassSession>> _loadRoutine() async {
    final repository = ref.read(routineRepositoryProvider);
    return await repository.getRoutine();
  }

  Future<void> saveClassSession(ClassSession session) async {
    try {
      final repository = ref.read(routineRepositoryProvider);
      await repository.saveClassSession(session);
      
      // Schedule class starting notifications (15 min prior)
      await NotificationService().scheduleClassReminder(session);
      
      state = await AsyncValue.guard(() => _loadRoutine());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteClassSession(String id) async {
    try {
      final repository = ref.read(routineRepositoryProvider);
      await repository.deleteClassSession(id);
      
      // Cancel class reminder notification
      await NotificationService().cancelClassReminder(id);
      
      state = await AsyncValue.guard(() => _loadRoutine());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Provider for presentation layer UI usage
final routineControllerProvider =
    AsyncNotifierProvider<RoutineController, List<ClassSession>>(() {
  return RoutineController();
});
