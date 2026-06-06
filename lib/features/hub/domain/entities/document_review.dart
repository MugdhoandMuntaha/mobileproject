class DocumentReview {
  final String id;
  final String documentId;
  final String userId;
  final String userEmail;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  const DocumentReview({
    required this.id,
    required this.documentId,
    required this.userId,
    required this.userEmail,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentReview &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          documentId == other.documentId &&
          userId == other.userId &&
          userEmail == other.userEmail &&
          rating == other.rating &&
          comment == other.comment &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      documentId.hashCode ^
      userId.hashCode ^
      userEmail.hashCode ^
      rating.hashCode ^
      comment.hashCode ^
      createdAt.hashCode;
}
