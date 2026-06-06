import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_constants.dart';
import '../controllers/tasks_controller.dart';
import '../../domain/entities/student_task.dart';
import 'widgets/add_task_modal.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openAddTask() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddTaskModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Tasks'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: const [
            Tab(text: 'Overdue'),
            Tab(text: 'Today'),
            Tab(text: 'Upcoming'),
            Tab(text: 'Done'),
          ],
        ),
      ),
      body: tasksState.when(
        data: (tasks) {
          final now = DateTime.now();
          final todayStart = DateTime(now.year, now.month, now.day);
          final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

          // Grouping logic
          final overdue = tasks.where((t) {
            return !t.isCompleted && t.deadline.isBefore(todayStart);
          }).toList();

          final today = tasks.where((t) {
            return !t.isCompleted &&
                t.deadline.isAfter(todayStart.subtract(const Duration(seconds: 1))) &&
                t.deadline.isBefore(todayEnd.add(const Duration(seconds: 1)));
          }).toList();

          final upcoming = tasks.where((t) {
            return !t.isCompleted && t.deadline.isAfter(todayEnd);
          }).toList();

          final completed = tasks.where((t) => t.isCompleted).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _TaskListSection(taskList: overdue, type: _TaskListType.overdue),
              _TaskListSection(taskList: today, type: _TaskListType.today),
              _TaskListSection(taskList: upcoming, type: _TaskListType.upcoming),
              _TaskListSection(taskList: completed, type: _TaskListType.completed),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading tasks: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddTask,
        tooltip: 'Add Study Task',
        child: const Icon(Icons.add_task),
      ),
    );
  }
}

enum _TaskListType { overdue, today, upcoming, completed }

class _TaskListSection extends ConsumerWidget {
  final List<StudentTask> taskList;
  final _TaskListType type;

  const _TaskListSection({
    required this.taskList,
    required this.type,
  });

  void _confirmDelete(BuildContext context, WidgetRef ref, StudentTask task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(tasksControllerProvider.notifier).deleteTask(task.id);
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

    if (taskList.isEmpty) {
      IconData icon;
      String message;
      Color iconColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.3);

      switch (type) {
        case _TaskListType.overdue:
          icon = Icons.error_outline_outlined;
          message = 'No overdue tasks!';
          iconColor = Colors.green.withValues(alpha: 0.5);
          break;
        case _TaskListType.today:
          icon = Icons.today_outlined;
          message = 'No tasks due today!';
          break;
        case _TaskListType.upcoming:
          icon = Icons.assignment_outlined;
          message = 'No upcoming tasks!';
          break;
        case _TaskListType.completed:
          icon = Icons.assignment_turned_in_outlined;
          message = 'No completed tasks yet!';
          break;
      }

      return Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceXL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 64, color: iconColor),
                const SizedBox(height: AppConstants.spaceM),
                Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppConstants.spaceM),
      itemCount: taskList.length,
      itemBuilder: (context, index) {
        final task = taskList[index];
        final formattedDeadline = DateFormat('MMM d, y • hh:mm a').format(task.deadline);
        final isOverdue = type == _TaskListType.overdue;

        return Card(
          margin: const EdgeInsets.only(bottom: AppConstants.spaceS),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spaceM,
              vertical: AppConstants.spaceS,
            ),
            leading: Checkbox(
              value: task.isCompleted,
              activeColor: colorScheme.primary,
              onChanged: (_) {
                ref.read(tasksControllerProvider.notifier).toggleTaskCompletion(task);
              },
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted
                          ? colorScheme.onSurfaceVariant.withValues(alpha: 0.6)
                          : (isOverdue ? colorScheme.error : colorScheme.onSurface),
                    ),
                  ),
                ),
                if (task.courseCode != null)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      task.courseCode!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  task.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 12,
                      color: isOverdue ? colorScheme.error : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formattedDeadline,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isOverdue ? colorScheme.error : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            trailing: IconButton(
              icon: Icon(Icons.delete_outline, color: colorScheme.error.withValues(alpha: 0.8)),
              onPressed: () => _confirmDelete(context, ref, task),
            ),
          ),
        );
      },
    );
  }
}
