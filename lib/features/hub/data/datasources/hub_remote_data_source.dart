import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/shared_document_model.dart';
import '../models/document_review_model.dart';

class HubRemoteDataSource {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<SharedDocumentModel>> getDocuments(String? courseCode) async {
    var query = _client.from('shared_documents').select();
    
    if (courseCode != null && courseCode.trim().isNotEmpty) {
      query = query.eq('courseCode', courseCode.trim().toUpperCase());
    }
    
    final List<dynamic> response = await query.order('createdAt', ascending: false);
    return response.map((json) => SharedDocumentModel.fromMap(json as Map<String, dynamic>)).toList();
  }

  Future<String> uploadPdf({
    required String fileName,
    required Uint8List fileBytes,
    required String path,
  }) async {
    // Upload bytes to Supabase Storage bucket named 'documents'
    await _client.storage.from('documents').uploadBinary(
          path,
          fileBytes,
          fileOptions: const FileOptions(contentType: 'application/pdf', cacheControl: '3600'),
        );

    // Get public URL
    final String publicUrl = _client.storage.from('documents').getPublicUrl(path);
    return publicUrl;
  }

  Future<void> saveDocumentMetadata(SharedDocumentModel doc) async {
    await _client.from('shared_documents').insert(doc.toMap());
  }

  // Fetch reviews for a specific document
  Future<List<DocumentReviewModel>> getReviews(String documentId) async {
    try {
      final List<dynamic> response = await _client
          .from('document_reviews')
          .select()
          .eq('document_id', documentId)
          .order('created_at', ascending: false);
      return response.map((json) => DocumentReviewModel.fromMap(json as Map<String, dynamic>)).toList();
    } catch (e) {
      // Return empty list if table doesn't exist yet
      return [];
    }
  }

  // Submit a review for a document
  Future<void> saveReview(DocumentReviewModel review) async {
    await _client.from('document_reviews').insert(review.toMap());
  }
}
