import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../main_layout.dart';
import '../../features/routine/presentation/views/routine_screen.dart';
import '../../features/tasks/presentation/views/tasks_screen.dart';
import '../../features/auth/presentation/views/login_screen.dart';
import '../../features/auth/presentation/views/signup_screen.dart';
import '../../features/ai/presentation/views/ai_screen.dart';
import '../../features/hub/presentation/views/hub_screen.dart';
import '../../features/home/presentation/views/home_screen.dart';
import '../providers/app_providers.dart';

// Simple placeholder screens for future phases to keep routing functional
class HubScreenPlaceholder extends StatelessWidget {
  const HubScreenPlaceholder({super.key});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'Collaborative Academic Hub (Phase 3)\nComing Soon',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class AiScreenPlaceholder extends StatelessWidget {
  const AiScreenPlaceholder({super.key});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'AI & Academic Intelligence (Phase 4)\nComing Soon',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

// Expose GoRouter as a provider to access Riverpod Auth State
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateChangesProvider);

  return GoRouter(
    initialLocation: '/home',
    navigatorKey: _rootNavigatorKey,
    redirect: (context, state) {
      // If authState is loading, don't redirect yet
      if (authState.isLoading) return null;

      final user = authState.value;
      final isLoggingIn = state.uri.path == '/login' || state.uri.path == '/signup';

      if (user == null) {
        // Direct unauthenticated users to login
        return isLoggingIn ? null : '/login';
      }

      // If logged in, block auth screens
      if (isLoggingIn) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return MainLayout(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/routine',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RoutineScreen(),
            ),
          ),
          GoRoute(
            path: '/tasks',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TasksScreen(),
            ),
          ),
          GoRoute(
            path: '/hub',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HubScreen(),
            ),
          ),
          GoRoute(
            path: '/ai',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AiScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});

