import '../../domain/entities/student_task.dart';

class StudentTaskModel extends StudentTask {
  const StudentTaskModel({
    required super.id,
    required super.title,
    required super.description,
    required super.deadline,
    required super.isCompleted,
    super.courseCode,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'deadline': deadline.toIso8601String(),
      'isCompleted': isCompleted,
      'courseCode': courseCode,
    };
  }

  factory StudentTaskModel.fromMap(Map<String, dynamic> map) {
    return StudentTaskModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      deadline: DateTime.parse(map['deadline'] as String),
      isCompleted: map['isCompleted'] is bool
          ? map['isCompleted'] as bool
          : (map['isCompleted'] as int) == 1,
      courseCode: map['courseCode'] as String?,
    );
  }

  factory StudentTaskModel.fromEntity(StudentTask entity) {
    return StudentTaskModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      deadline: entity.deadline,
      isCompleted: entity.isCompleted,
      courseCode: entity.courseCode,
    );
  }
}
