import '../entities/class_session.dart';

abstract class RoutineRepository {
  Future<List<ClassSession>> getRoutine();
  Future<void> saveClassSession(ClassSession session);
  Future<void> deleteClassSession(String id);
}
