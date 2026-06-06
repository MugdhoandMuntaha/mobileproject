import 'dart:typed_data';
import '../entities/shared_document.dart';
import '../entities/document_review.dart';

abstract class HubRepository {
  Future<List<SharedDocument>> getDocuments(String? courseCode);
  
  Future<void> uploadAndShareDocument({
    required String fileName,
    required Uint8List fileBytes,
    required String courseCode,
  });

  Future<List<DocumentReview>> getReviews(String documentId);

  Future<void> submitReview({
    required String documentId,
    required String userId,
    required String userEmail,
    required int rating,
    String? comment,
  });
}
