import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://kkxnuxrwatrrsvklocuy.supabase.co',
    publishableKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtreG51eHJ3YXRycnN2a2xvY3V5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA3MjExMTMsImV4cCI6MjA5NjI5NzExM30.50Uu6hiWhCX8MGGvR_cwDqKEAkiEivYzkkuHg6R7gjI',
  );
  await NotificationService().init();
  runApp(
    const ProviderScope(
      child: UniHubApp(),
    ),
  );
}

class UniHubApp extends ConsumerWidget {
  const UniHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'UniHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // Harmonious system-based dark/light toggle
      routerConfig: router,
    );
  }
}
