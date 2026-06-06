import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../../../core/errors/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  sb.SupabaseClient get _client {
    return sb.Supabase.instance.client;
  }

  bool get _isInitialized {
    try {
      sb.Supabase.instance;
      return true;
    } catch (_) {
      return false;
    }
  }

  // Local controller to stream auth state changes for mock mode
  final StreamController<UserEntity?> _mockStreamController = StreamController<UserEntity?>.broadcast();
  UserEntity? _mockUser;

  @override
  Future<UserEntity?> getCurrentUser() async {
    if (!_isInitialized) {
      return _mockUser;
    }
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return UserEntity(id: user.id, email: user.email ?? '');
  }

  @override
  Future<UserEntity> signIn(String email, String password) async {
    // 1. Local/Mock Sandbox Mode Fallback
    if (!_isInitialized) {
      if (email.trim().toLowerCase().endsWith('.edu')) {
        _mockUser = UserEntity(id: 'mock-user-123', email: email);
        _mockStreamController.add(_mockUser);
        return _mockUser!;
      } else {
        throw const DatabaseFailure('Offline Mode: Registration/Login restricted to emails ending in .edu');
      }
    }

    // 2. Production Supabase Call
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) throw const DatabaseFailure('Login failed: user was empty');
      return UserEntity(id: user.id, email: user.email ?? '');
    } on sb.AuthException catch (e) {
      throw DatabaseFailure(e.message);
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }

  @override
  Future<UserEntity> signUp(String email, String password) async {
    // Restrict signup to university email domains (ends with .edu)
    final trimmedEmail = email.trim().toLowerCase();
    final bool isValidUniEmail = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.edu$').hasMatch(trimmedEmail);

    if (!isValidUniEmail) {
      throw const DatabaseFailure(
        'Registration Restricted: Please use a valid university email address (ending in .edu).'
      );
    }

    // 1. Mock sandbox mode fallback
    if (!_isInitialized) {
      _mockUser = UserEntity(id: 'mock-user-123', email: email);
      _mockStreamController.add(_mockUser);
      return _mockUser!;
    }

    // 2. Supabase Cloud Signup
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) throw const DatabaseFailure('Signup failed: user was empty');
      return UserEntity(id: user.id, email: user.email ?? '');
    } on sb.AuthException catch (e) {
      throw DatabaseFailure(e.message);
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    if (!_isInitialized) {
      _mockUser = null;
      _mockStreamController.add(null);
      return;
    }
    await _client.auth.signOut();
  }

  @override
  Stream<UserEntity?> get authStateChanges {
    if (!_isInitialized) {
      return _mockStreamController.stream;
    }
    return _client.auth.onAuthStateChange.map((data) {
      final user = data.session?.user;
      if (user == null) return null;
      return UserEntity(id: user.id, email: user.email ?? '');
    });
  }
}
