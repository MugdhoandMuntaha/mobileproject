import '../../domain/entities/class_session.dart';
import '../../domain/repositories/routine_repository.dart';
import '../datasources/routine_local_data_source.dart';
import '../models/class_session_model.dart';

class RoutineRepositoryImpl implements RoutineRepository {
  final RoutineLocalDataSource _localDataSource;

  RoutineRepositoryImpl(this._localDataSource);

  @override
  Future<List<ClassSession>> getRoutine() async {
    return await _localDataSource.getRoutine();
  }

  @override
  Future<void> saveClassSession(ClassSession session) async {
    await _localDataSource.saveClassSession(ClassSessionModel.fromEntity(session));
  }

  @override
  Future<void> deleteClassSession(String id) async {
    await _localDataSource.deleteClassSession(id);
  }
}
