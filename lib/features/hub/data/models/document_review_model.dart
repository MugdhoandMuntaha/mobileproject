import '../../domain/entities/document_review.dart';

class DocumentReviewModel extends DocumentReview {
  const DocumentReviewModel({
    required super.id,
    required super.documentId,
    required super.userId,
    required super.userEmail,
    required super.rating,
    super.comment,
    required super.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'document_id': documentId,
      'user_id': userId,
      'user_email': userEmail,
      'rating': rating,
      'comment': comment,
    };
  }

  factory DocumentReviewModel.fromMap(Map<String, dynamic> map) {
    return DocumentReviewModel(
      id: map['id'] as String,
      documentId: map['document_id'] as String,
      userId: map['user_id'] as String,
      userEmail: map['user_email'] as String? ?? 'student@university.edu',
      rating: map['rating'] as int,
      comment: map['comment'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
