class SharedDocument {
  final String id;
  final String fileName;
  final String courseCode;
  final String uploaderId;
  final String downloadUrl;
  final String createdAt;

  const SharedDocument({
    required this.id,
    required this.fileName,
    required this.courseCode,
    required this.uploaderId,
    required this.downloadUrl,
    required this.createdAt,
  });
}
