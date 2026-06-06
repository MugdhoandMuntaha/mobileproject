class StudentTask {
  final String id;
  final String title;
  final String description;
  final DateTime deadline;
  final bool isCompleted;
  final String? courseCode; // Links to routine_schedule.courseCode

  const StudentTask({
    required this.id,
    required this.title,
    required this.description,
    required this.deadline,
    required this.isCompleted,
    this.courseCode,
  });

  StudentTask copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? deadline,
    bool? isCompleted,
    String? courseCode,
  }) {
    return StudentTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      isCompleted: isCompleted ?? this.isCompleted,
      courseCode: courseCode ?? this.courseCode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentTask &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          deadline == other.deadline &&
          isCompleted == other.isCompleted &&
          courseCode == other.courseCode;

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      description.hashCode ^
      deadline.hashCode ^
      isCompleted.hashCode ^
      courseCode.hashCode;
}
