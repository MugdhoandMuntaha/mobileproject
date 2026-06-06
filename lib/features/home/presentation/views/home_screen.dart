import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../routine/presentation/controllers/routine_controller.dart';
import '../../../tasks/presentation/controllers/tasks_controller.dart';
import '../../../hub/presentation/controllers/hub_controller.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _courseCodeController = TextEditingController();
  final _courseNameController = TextEditingController();
  final _adminFormKey = GlobalKey<FormState>();
  bool _isCreatingCourse = false;

  @override
  void dispose() {
    _courseCodeController.dispose();
    _courseNameController.dispose();
    super.dispose();
  }

  Future<void> _createNewCourse(BuildContext context, ScaffoldMessengerState scaffoldMessenger) async {
    if (!_adminFormKey.currentState!.validate()) return;

    setState(() {
      _isCreatingCourse = true;
    });

    final code = _courseCodeController.text.trim().toUpperCase();
    final name = _courseNameController.text.trim();

    try {
      await Supabase.instance.client.from('courses').insert({
        'code': code,
        'name': name,
      });

      _courseCodeController.clear();
      _courseNameController.clear();

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Course $code created successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Refresh providers
      ref.invalidate(coursesProvider);
      ref.invalidate(hubControllerProvider);
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Failed to create course: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCreatingCourse = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final userProfileAsync = ref.watch(userProfileProvider);
    final routineAsync = ref.watch(routineControllerProvider);
    final tasksAsync = ref.watch(tasksControllerProvider);
    final hubAsync = ref.watch(hubControllerProvider);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // Filter today's classes
    final todayWeekday = DateTime.now().weekday; // 1 = Monday, 7 = Sunday
    int classesTodayCount = 0;
    if (routineAsync is AsyncData) {
      classesTodayCount = routineAsync.value!
          .where((session) => session.dayOfWeek == todayWeekday)
          .length;
    }

    // Filter pending tasks
    int pendingTasksCount = 0;
    if (tasksAsync is AsyncData) {
      pendingTasksCount = tasksAsync.value!.where((task) => !task.isCompleted).length;
    }

    // Total shared documents
    int totalSharedDocs = 0;
    if (hubAsync is AsyncData) {
      totalSharedDocs = hubAsync.value!.length;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'UniHub Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(userProfileProvider);
              ref.invalidate(routineControllerProvider);
              ref.invalidate(tasksControllerProvider);
              ref.invalidate(hubControllerProvider);
              ref.invalidate(coursesProvider);
            },
            tooltip: 'Refresh Dashboard',
          ),
        ],
      ),
      body: userProfileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (profile) {
          if (profile == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_circle_outlined, size: 64, color: colorScheme.primary),
                  const SizedBox(height: AppConstants.spaceM),
                  Text(
                    'Please log in to view your dashboard',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceL),
                  ElevatedButton.icon(
                    onPressed: () => context.go('/login'),
                    icon: const Icon(Icons.login),
                    label: const Text('Go to Login'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                  ),
                ],
              ),
            );
          }

          final String email = profile['email'] ?? 'student@university.edu';
          final bool isAdmin = profile['is_admin'] ?? false;
          final String roleText = isAdmin ? 'Administrator' : 'Student';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spaceM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Profile Welcome Card with Gradient
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusL)),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppConstants.radiusL),
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primaryContainer,
                          colorScheme.primary.withValues(alpha: 0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.all(AppConstants.spaceL),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: colorScheme.onPrimaryContainer,
                              child: Text(
                                email.substring(0, 1).toUpperCase(),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppConstants.spaceM),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Welcome back,',
                                    style: TextStyle(
                                      color: colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colorScheme.onPrimaryContainer,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceL),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spaceM,
                                vertical: AppConstants.spaceXS,
                              ),
                              decoration: BoxDecoration(
                                color: isAdmin ? Colors.redAccent.withValues(alpha: 0.2) : Colors.greenAccent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                border: Border.all(
                                  color: isAdmin ? Colors.redAccent : Colors.greenAccent,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                roleText,
                                style: TextStyle(
                                  color: isAdmin ? Colors.redAccent[100] : Colors.greenAccent[100],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                ref.read(authControllerProvider.notifier).logout();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.onError,
                                backgroundColor: colorScheme.error.withValues(alpha: 0.2),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppConstants.spaceM,
                                  vertical: AppConstants.spaceXS,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                  side: BorderSide(color: colorScheme.error),
                                ),
                              ),
                              icon: const Icon(Icons.logout, size: 16),
                              label: const Text(
                                'Log Out',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceL),

                // 2. Summary Statistics Section
                Text(
                  'Your Day at a Glance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        context,
                        title: 'Today\'s Classes',
                        count: '$classesTodayCount',
                        icon: Icons.calendar_today_rounded,
                        color: Colors.amber,
                        onTap: () => context.go('/routine'),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceS),
                    Expanded(
                      child: _buildStatCard(
                        context,
                        title: 'Tasks Left',
                        count: '$pendingTasksCount',
                        icon: Icons.checklist_rounded,
                        color: Colors.green,
                        onTap: () => context.go('/tasks'),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceS),
                    Expanded(
                      child: _buildStatCard(
                        context,
                        title: 'Shared Files',
                        count: '$totalSharedDocs',
                        icon: Icons.folder_shared_rounded,
                        color: Colors.blue,
                        onTap: () => context.go('/hub'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceL),

                // 3. Quick Actions Feature Grid
                Text(
                  'Quick Navigation',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppConstants.spaceS,
                  mainAxisSpacing: AppConstants.spaceS,
                  childAspectRatio: 1.4,
                  children: [
                    _buildFeatureCard(
                      context,
                      title: 'Class Routine',
                      description: 'Weekly schedule & room numbers',
                      icon: Icons.schedule_rounded,
                      color: Colors.amber,
                      route: '/routine',
                    ),
                    _buildFeatureCard(
                      context,
                      title: 'Smart Tasks',
                      description: 'Assignments, quizzes & tasks',
                      icon: Icons.assignment_rounded,
                      color: Colors.green,
                      route: '/tasks',
                    ),
                    _buildFeatureCard(
                      context,
                      title: 'Academic Hub',
                      description: 'Shared documents & notes',
                      icon: Icons.folder_copy_rounded,
                      color: Colors.blue,
                      route: '/hub',
                    ),
                    _buildFeatureCard(
                      context,
                      title: 'AI Advisor',
                      description: 'Gemini-powered flashcards & OCR',
                      icon: Icons.psychology_rounded,
                      color: Colors.purple,
                      route: '/ai',
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceL),

                // 4. Admin Portal: Create Course Section (Conditional)
                if (isAdmin) ...[
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spaceM),
                      child: Form(
                        key: _adminFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                           children: [
                            Row(
                              children: [
                                Icon(Icons.admin_panel_settings_rounded, color: colorScheme.error),
                                const SizedBox(width: AppConstants.spaceS),
                                Text(
                                  'Admin Portal: Manage Courses',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: colorScheme.error,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            TextFormField(
                              controller: _courseCodeController,
                              decoration: const InputDecoration(
                                labelText: 'New Course Code',
                                hintText: 'e.g. CSE 101',
                                helperText: 'Unique identifiers only',
                              ),
                              textCapitalization: TextCapitalization.characters,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Course code is required';
                                if (value.trim().length < 3) return 'Invalid code format';
                                return null;
                              },
                            ),
                            const SizedBox(height: AppConstants.spaceM),
                            TextFormField(
                              controller: _courseNameController,
                              decoration: const InputDecoration(
                                labelText: 'Course Name',
                                hintText: 'e.g. Data Structures and Algorithms',
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty ? 'Course name is required' : null,
                            ),
                            const SizedBox(height: AppConstants.spaceL),
                            ElevatedButton.icon(
                              onPressed: _isCreatingCourse ? null : () => _createNewCourse(context, scaffoldMessenger),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.error,
                                foregroundColor: colorScheme.onError,
                                padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceM),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                ),
                              ),
                              icon: _isCreatingCourse
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.add_circle_outline_rounded),
                              label: const Text(
                                'Create Course',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceXL),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String count,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceM, horizontal: AppConstants.spaceS),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceXS),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: AppConstants.spaceS),
              Text(
                count,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppConstants.spaceXS),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required String route,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: () => context.go(route),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spaceXS),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppConstants.radiusS),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4), size: 14),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: AppConstants.spaceXS),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
