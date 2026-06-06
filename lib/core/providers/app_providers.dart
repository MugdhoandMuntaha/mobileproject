import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/routine/data/datasources/routine_local_data_source.dart';
import '../../features/routine/data/repositories/routine_repository_impl.dart';
import '../../features/routine/domain/repositories/routine_repository.dart';
import '../../features/tasks/data/datasources/tasks_local_data_source.dart';
import '../../features/tasks/data/repositories/tasks_repository_impl.dart';
import '../../features/tasks/domain/repositories/tasks_repository.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../services/gemini_service.dart';

import '../../features/flashcards/data/datasources/flashcards_local_data_source.dart';
import '../../features/flashcards/data/repositories/flashcards_repository_impl.dart';
import '../../features/flashcards/domain/repositories/flashcards_repository.dart';

import '../../features/hub/data/datasources/hub_remote_data_source.dart';
import '../../features/hub/data/repositories/hub_repository_impl.dart';
import '../../features/hub/domain/repositories/hub_repository.dart';

// Routine Data Source Provider
final routineLocalDataSourceProvider = Provider<RoutineLocalDataSource>((ref) {
  return RoutineLocalDataSource();
});

// Routine Repository Provider
final routineRepositoryProvider = Provider<RoutineRepository>((ref) {
  return RoutineRepositoryImpl(ref.watch(routineLocalDataSourceProvider));
});

// Tasks Data Source Provider
final tasksLocalDataSourceProvider = Provider<TasksLocalDataSource>((ref) {
  return TasksLocalDataSource();
});

// Tasks Repository Provider
final tasksRepositoryProvider = Provider<TasksRepository>((ref) {
  return TasksRepositoryImpl(ref.watch(tasksLocalDataSourceProvider));
});

// Auth Repository Provider (Singleton)
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

// Stream Provider for auth state updates
final authStateChangesProvider = StreamProvider<UserEntity?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// Gemini AI Service Provider (Singleton)
final geminiServiceProvider = Provider<GeminiService>((ref) {
  return GeminiService();
});

// Flashcards Data Source Provider
final flashcardsLocalDataSourceProvider = Provider<FlashcardsLocalDataSource>((ref) {
  return FlashcardsLocalDataSource();
});

// Flashcards Repository Provider
final flashcardsRepositoryProvider = Provider<FlashcardsRepository>((ref) {
  return FlashcardsRepositoryImpl(ref.watch(flashcardsLocalDataSourceProvider));
});

// Hub Remote Data Source Provider
final hubRemoteDataSourceProvider = Provider<HubRemoteDataSource>((ref) {
  return HubRemoteDataSource();
});

// Hub Repository Provider
final hubRepositoryProvider = Provider<HubRepository>((ref) {
  return HubRepositoryImpl(ref.watch(hubRemoteDataSourceProvider));
});

// Fetch user profile from Supabase profiles table
final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return null;
  
  try {
    final response = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (response != null) {
      return response;
    }
  } catch (_) {}
  
  // Fallback if profiles table is not created/accessible yet
  return {
    'id': user.id,
    'email': user.email,
    'is_admin': user.email == 'admin@university.edu' || user.email.startsWith('admin.'),
  };
});

// Fetch active courses from Supabase courses table
final coursesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final response = await Supabase.instance.client
        .from('courses')
        .select()
        .order('code', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  } catch (e) {
    // Fallback courses if table doesn't exist yet
    return [
      {'code': 'CSE 101', 'name': 'Introduction to Computer Science'},
      {'code': 'EEE 102', 'name': 'Principles of Electrical Engineering'},
      {'code': 'PHY 103', 'name': 'Physics for Engineers'},
      {'code': 'BIO 104', 'name': 'Introductory Biology'},
    ];
  }
});


