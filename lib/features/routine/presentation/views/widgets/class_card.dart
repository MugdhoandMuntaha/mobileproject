import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../domain/entities/class_session.dart';
import '../../controllers/routine_controller.dart';
import '../../../../tasks/presentation/controllers/tasks_controller.dart';

class ClassCard extends ConsumerWidget {
  final ClassSession session;

  const ClassCard({
    super.key,
    required this.session,
  });

  void _showLinkedTasks(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _LinkedTasksDrawer(session: session),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Class Session?'),
        content: Text('Are you sure you want to remove "${session.subjectName}" from your routine?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(routineControllerProvider.notifier).deleteClassSession(session.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final cardColor = Color(session.colorValue);
    
    // Watch linked tasks to display a task count badge
    final tasksAsync = ref.watch(courseTasksProvider(session.courseCode));

    return Card(
      margin: const EdgeInsets.symmetric(vertical: AppConstants.spaceS),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showLinkedTasks(context, ref),
        onLongPress: () => _confirmDelete(context, ref),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: cardColor,
                width: 6.0,
              ),
            ),
          ),
          padding: const EdgeInsets.all(AppConstants.spaceM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subject & Code
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.courseCode,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: cardColor,
                                letterSpacing: 1.2,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          session.subjectName,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                height: 1.1,
                              ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Linked tasks badge
                  tasksAsync.maybeWhen(
                    data: (tasks) {
                      final pendingCount = tasks.where((t) => !t.isCompleted).length;
                      if (pendingCount == 0) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: colorScheme.error,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.assignment_outlined, size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              '$pendingCount task${pendingCount > 1 ? 's' : ''}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceM),

              // Location, Teacher and Time details
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Time
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        '${session.startTime} - ${session.endTime}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                  
                  // Room
                  Row(
                    children: [
                      Icon(Icons.room_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        'Room ${session.roomNo}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Teacher
                  Row(
                    children: [
                      Icon(Icons.person_outline, size: 16, color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        session.teacherName,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  
                  // Building
                  Row(
                    children: [
                      Icon(Icons.apartment_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        session.buildingName,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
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

// Bottom sheet showing tasks associated with selected ClassSession
class _LinkedTasksDrawer extends ConsumerWidget {
  final ClassSession session;

  const _LinkedTasksDrawer({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final tasksAsync = ref.watch(courseTasksProvider(session.courseCode));

    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceM),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppConstants.radiusXL),
          topRight: Radius.circular(AppConstants.radiusXL),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppConstants.spaceM),
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          
          Text(
            'Tasks for ${session.courseCode}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Color(session.colorValue),
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.spaceM),

          tasksAsync.when(
            data: (tasks) {
              final pendingTasks = tasks.where((t) => !t.isCompleted).toList();
              if (pendingTasks.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceXL),
                  child: Column(
                    children: [
                      Icon(Icons.assignment_turned_in_outlined, size: 48, color: colorScheme.primary.withValues(alpha: 0.5)),
                      const SizedBox(height: 8),
                      const Text(
                        'No pending tasks for this class!',
                        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                    ],
                  ),
                );
              }

              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: pendingTasks.length,
                  itemBuilder: (context, index) {
                    final task = pendingTasks[index];
                    final daysLeft = task.deadline.difference(DateTime.now()).inDays;
                    String dueText = 'Due in $daysLeft day${daysLeft > 1 ? 's' : ''}';
                    if (daysLeft == 0) dueText = 'Due Today';
                    if (daysLeft < 0) dueText = 'Overdue by ${-daysLeft} day${-daysLeft > 1 ? 's' : ''}';

                    return ListTile(
                      leading: Checkbox(
                        value: task.isCompleted,
                        onChanged: (_) {
                          ref.read(tasksControllerProvider.notifier).toggleTaskCompletion(task);
                          // Refresh current local providers
                          ref.invalidate(courseTasksProvider(session.courseCode));
                        },
                      ),
                      title: Text(
                        task.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(task.description),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: daysLeft < 0 
                              ? colorScheme.errorContainer 
                              : colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          dueText,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: daysLeft < 0 
                                ? colorScheme.onErrorContainer 
                                : colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error loading tasks: $err')),
          ),
          const SizedBox(height: AppConstants.spaceM),
        ],
      ),
    );
  }
}
