import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../domain/entities/class_session.dart';
import '../../controllers/routine_controller.dart';

class AddClassModal extends ConsumerStatefulWidget {
  const AddClassModal({super.key});

  @override
  ConsumerState<AddClassModal> createState() => _AddClassModalState();
}

class _AddClassModalState extends ConsumerState<AddClassModal> {
  final _formKey = GlobalKey<FormState>();
  final _courseCodeController = TextEditingController();
  final _subjectNameController = TextEditingController();
  final _teacherNameController = TextEditingController();
  final _roomNoController = TextEditingController();
  final _buildingNameController = TextEditingController();

  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int _selectedDay = 1; // Monday by default
  int _selectedColor = 0xFF6750A4; // Default primary color

  final List<int> _colorPalette = [
    0xFF6750A4, // Purple
    0xFF0288D1, // Light Blue
    0xFF2E7D32, // Green
    0xFFE65100, // Orange
    0xFFC2185B, // Pink
    0xFF00796B, // Teal
    0xFFD32F2F, // Red
    0xFF689F38, // Light Green
  ];

  final List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void dispose() {
    _courseCodeController.dispose();
    _subjectNameController.dispose();
    _teacherNameController.dispose();
    _roomNoController.dispose();
    _buildingNameController.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart
          ? (_startTime ?? const TimeOfDay(hour: 9, minute: 0))
          : (_endTime ?? const TimeOfDay(hour: 10, minute: 15)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return 'Not set';
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both Start and End times.')),
      );
      return;
    }

    // Basic time order validation
    final startMinutes = _startTime!.hour * 60 + _startTime!.minute;
    final endMinutes = _endTime!.hour * 60 + _endTime!.minute;
    if (startMinutes >= endMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after Start time.')),
      );
      return;
    }

    final newSession = ClassSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      courseCode: _courseCodeController.text.trim().toUpperCase(),
      subjectName: _subjectNameController.text.trim(),
      teacherName: _teacherNameController.text.trim(),
      roomNo: _roomNoController.text.trim(),
      buildingName: _buildingNameController.text.trim(),
      startTime: _formatTimeOfDay(_startTime),
      endTime: _formatTimeOfDay(_endTime),
      dayOfWeek: _selectedDay,
      colorValue: _selectedColor,
    );

    ref.read(routineControllerProvider.notifier).saveClassSession(newSession);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.only(
        left: AppConstants.spaceM,
        right: AppConstants.spaceM,
        top: AppConstants.spaceM,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppConstants.spaceM,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppConstants.radiusXL),
          topRight: Radius.circular(AppConstants.radiusXL),
        ),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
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
                'Add Class Session',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.spaceM),

              // Fields
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _courseCodeController,
                      decoration: const InputDecoration(
                        labelText: 'Course Code',
                        hintText: 'e.g. CSE 101',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceS),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _subjectNameController,
                      decoration: const InputDecoration(
                        labelText: 'Subject Name',
                        hintText: 'e.g. Algorithms',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceS),
              TextFormField(
                controller: _teacherNameController,
                decoration: const InputDecoration(
                  labelText: 'Instructor Name',
                  hintText: 'e.g. Dr. Jane Smith',
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AppConstants.spaceS),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _roomNoController,
                      decoration: const InputDecoration(
                        labelText: 'Room No',
                        hintText: 'e.g. 302B',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceS),
                  Expanded(
                    child: TextFormField(
                      controller: _buildingNameController,
                      decoration: const InputDecoration(
                        labelText: 'Building',
                        hintText: 'e.g. Science Annex',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceM),

              // Weekday Dropdown
              DropdownButtonFormField<int>(
                initialValue: _selectedDay,
                decoration: const InputDecoration(labelText: 'Day of Week'),
                items: List.generate(_weekdays.length, (index) {
                  return DropdownMenuItem<int>(
                    value: index + 1,
                    child: Text(_weekdays[index]),
                  );
                }),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedDay = val;
                    });
                  }
                },
              ),
              const SizedBox(height: AppConstants.spaceM),

              // Time Pickers
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectTime(context, true),
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppConstants.spaceM,
                            horizontal: AppConstants.spaceS),
                        decoration: BoxDecoration(
                          border: Border.all(color: colorScheme.outlineVariant),
                          borderRadius: BorderRadius.circular(AppConstants.radiusM),
                        ),
                        child: Column(
                          children: [
                            const Text('Start Time',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text(
                              _startTime != null
                                  ? _startTime!.format(context)
                                  : 'Select',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _startTime != null
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceM),
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectTime(context, false),
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppConstants.spaceM,
                            horizontal: AppConstants.spaceS),
                        decoration: BoxDecoration(
                          border: Border.all(color: colorScheme.outlineVariant),
                          borderRadius: BorderRadius.circular(AppConstants.radiusM),
                        ),
                        child: Column(
                          children: [
                            const Text('End Time',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text(
                              _endTime != null
                                  ? _endTime!.format(context)
                                  : 'Select',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _endTime != null
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceM),

              // Accent Color Palette
              Text(
                'Class Card Color',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: AppConstants.spaceS),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _colorPalette.length,
                  separatorBuilder: (_, __) => const SizedBox(width: AppConstants.spaceS),
                  itemBuilder: (context, index) {
                    final colorHex = _colorPalette[index];
                    final isSelected = _selectedColor == colorHex;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedColor = colorHex;
                        });
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Color(colorHex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.onSurface
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 20)
                            : null,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spaceXL),

              // Submit Button
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceM),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                ),
                child: const Text(
                  'Add Class',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
