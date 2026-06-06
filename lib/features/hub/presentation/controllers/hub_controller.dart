import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/shared_document.dart';
import '../../../../core/providers/app_providers.dart';

// Filter state provider using modern Notifier
class SelectedCourseCode extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? val) {
    state = val;
  }
}

final selectedCourseCodeProvider = NotifierProvider<SelectedCourseCode, String?>(() {
  return SelectedCourseCode();
});

class HubController extends AsyncNotifier<List<SharedDocument>> {
  @override
  FutureOr<List<SharedDocument>> build() async {
    final courseCode = ref.watch(selectedCourseCodeProvider);
    return _loadDocuments(courseCode);
  }

  Future<List<SharedDocument>> _loadDocuments(String? courseCode) async {
    final repository = ref.read(hubRepositoryProvider);
    return await repository.getDocuments(courseCode);
  }

  Future<void> uploadAndShareDocument({
    required String fileName,
    required Uint8List fileBytes,
    required String courseCode,
  }) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(hubRepositoryProvider);
      await repository.uploadAndShareDocument(
        fileName: fileName,
        fileBytes: fileBytes,
        courseCode: courseCode,
      );
      
      // Force reload by re-reading the active filter
      final activeCourseCode = ref.read(selectedCourseCodeProvider);
      state = await AsyncValue.guard(() => _loadDocuments(activeCourseCode));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    final activeCourseCode = ref.read(selectedCourseCodeProvider);
    state = await AsyncValue.guard(() => _loadDocuments(activeCourseCode));
  }
}

// Controller Provider Definition
final hubControllerProvider =
    AsyncNotifierProvider<HubController, List<SharedDocument>>(() {
  return HubController();
});
