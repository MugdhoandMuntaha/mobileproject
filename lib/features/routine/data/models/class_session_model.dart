import '../../domain/entities/class_session.dart';

class ClassSessionModel extends ClassSession {
  const ClassSessionModel({
    required super.id,
    required super.courseCode,
    required super.subjectName,
    required super.teacherName,
    required super.roomNo,
    required super.buildingName,
    required super.startTime,
    required super.endTime,
    required super.dayOfWeek,
    required super.colorValue,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'courseCode': courseCode,
      'subjectName': subjectName,
      'teacherName': teacherName,
      'roomNo': roomNo,
      'buildingName': buildingName,
      'startTime': startTime,
      'endTime': endTime,
      'dayOfWeek': dayOfWeek,
      'colorValue': colorValue,
    };
  }

  factory ClassSessionModel.fromMap(Map<String, dynamic> map) {
    return ClassSessionModel(
      id: map['id'] as String,
      courseCode: map['courseCode'] as String? ?? '',
      subjectName: map['subjectName'] as String,
      teacherName: map['teacherName'] as String,
      roomNo: map['roomNo'] as String,
      buildingName: map['buildingName'] as String,
      startTime: map['startTime'] as String,
      endTime: map['endTime'] as String,
      dayOfWeek: map['dayOfWeek'] as int,
      colorValue: map['colorValue'] as int,
    );
  }

  factory ClassSessionModel.fromEntity(ClassSession entity) {
    return ClassSessionModel(
      id: entity.id,
      courseCode: entity.courseCode,
      subjectName: entity.subjectName,
      teacherName: entity.teacherName,
      roomNo: entity.roomNo,
      buildingName: entity.buildingName,
      startTime: entity.startTime,
      endTime: entity.endTime,
      dayOfWeek: entity.dayOfWeek,
      colorValue: entity.colorValue,
    );
  }
}
