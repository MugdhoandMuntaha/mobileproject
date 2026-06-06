import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../controllers/routine_controller.dart';
import 'widgets/add_class_modal.dart';
import 'widgets/class_card.dart';

class RoutineScreen extends ConsumerStatefulWidget {
  const RoutineScreen({super.key});

  @override
  ConsumerState<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends ConsumerState<RoutineScreen> {
  int _selectedDay = DateTime.now().weekday; // Default to current system day (1=Mon, 7=Sun)

  final List<String> _daysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final List<String> _daysFull = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];

  void _openAddClass() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddClassModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final routineState = ref.watch(routineControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Routine'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: _openAddClass,
            tooltip: 'Add Class Session',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Weekly capsule calendar selector
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceS),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
              child: Row(
                children: List.generate(7, (index) {
                  final dayNum = index + 1;
                  final isSelected = _selectedDay == dayNum;
                  final isToday = DateTime.now().weekday == dayNum;

                  return Padding(
                    padding: const EdgeInsets.only(right: AppConstants.spaceS),
                    child: ChoiceChip(
                      label: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _daysShort[index],
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
                            ),
                          ),
                          if (isToday)
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected ? colorScheme.onPrimary : colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                      selected: isSelected,
                      selectedColor: colorScheme.primary,
                      backgroundColor: colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppConstants.radiusXL),
                        side: BorderSide(
                          color: isToday
                              ? colorScheme.primary.withValues(alpha: 0.5)
                              : colorScheme.outlineVariant.withValues(alpha: 0.2),
                        ),
                      ),
                      showCheckmark: false,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedDay = dayNum;
                          });
                        }
                      },
                    ),
                  );
                }),
              ),
            ),
          ),

          // Timeline Header
          Padding(
            padding: const EdgeInsets.all(AppConstants.spaceM),
            child: Text(
              'Schedule for ${_daysFull[_selectedDay - 1]}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),

          // Class session timeline list
          Expanded(
            child: routineState.when(
              data: (sessions) {
                final filteredSessions = sessions
                    .where((s) => s.dayOfWeek == _selectedDay)
                    .toList();

                // Sort classes by start time
                filteredSessions.sort((a, b) => a.startTime.compareTo(b.startTime));

                if (filteredSessions.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceXL),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 72,
                              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: AppConstants.spaceM),
                            Text(
                              'No classes scheduled today!',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: AppConstants.spaceS),
                            Text(
                              'Enjoy your free time or add a new lecture using the + icon at the top.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
                  itemCount: filteredSessions.length,
                  itemBuilder: (context, index) {
                    return ClassCard(session: filteredSessions[index]);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Text('Error loading class routine: $err'),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddClass,
        label: const Text('Add Class'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}
