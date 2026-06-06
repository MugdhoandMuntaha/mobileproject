import '../../domain/entities/shared_document.dart';

class SharedDocumentModel extends SharedDocument {
  const SharedDocumentModel({
    required super.id,
    required super.fileName,
    required super.courseCode,
    required super.uploaderId,
    required super.downloadUrl,
    required super.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'courseCode': courseCode,
      'uploaderId': uploaderId,
      'downloadUrl': downloadUrl,
      'createdAt': createdAt,
    };
  }

  factory SharedDocumentModel.fromMap(Map<String, dynamic> map) {
    return SharedDocumentModel(
      id: map['id'] as String,
      fileName: map['fileName'] as String,
      courseCode: map['courseCode'] as String,
      uploaderId: map['uploaderId'] as String,
      downloadUrl: map['downloadUrl'] as String,
      createdAt: map['createdAt'] as String,
    );
  }

  factory SharedDocumentModel.fromEntity(SharedDocument entity) {
    return SharedDocumentModel(
      id: entity.id,
      fileName: entity.fileName,
      courseCode: entity.courseCode,
      uploaderId: entity.uploaderId,
      downloadUrl: entity.downloadUrl,
      createdAt: entity.createdAt,
    );
  }
}
