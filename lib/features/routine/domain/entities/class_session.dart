class ClassSession {
  final String id;
  final String courseCode;
  final String subjectName;
  final String teacherName;
  final String roomNo;
  final String buildingName;
  final String startTime; // "HH:mm" format (e.g., "09:00")
  final String endTime;   // "HH:mm" format (e.g., "10:15")
  final int dayOfWeek;    // 1 = Monday, 7 = Sunday
  final int colorValue;   // Background color representation

  const ClassSession({
    required this.id,
    required this.courseCode,
    required this.subjectName,
    required this.teacherName,
    required this.roomNo,
    required this.buildingName,
    required this.startTime,
    required this.endTime,
    required this.dayOfWeek,
    required this.colorValue,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClassSession &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          courseCode == other.courseCode &&
          subjectName == other.subjectName &&
          teacherName == other.teacherName &&
          roomNo == other.roomNo &&
          buildingName == other.buildingName &&
          startTime == other.startTime &&
          endTime == other.endTime &&
          dayOfWeek == other.dayOfWeek &&
          colorValue == other.colorValue;

  @override
  int get hashCode =>
      id.hashCode ^
      courseCode.hashCode ^
      subjectName.hashCode ^
      teacherName.hashCode ^
      roomNo.hashCode ^
      buildingName.hashCode ^
      startTime.hashCode ^
      endTime.hashCode ^
      dayOfWeek.hashCode ^
      colorValue.hashCode;
}
