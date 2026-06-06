import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/document_review.dart';
import '../../../../core/providers/app_providers.dart';

// Reviews provider keyed by document ID using a family of simple FutureProviders for the list,
// and a dedicated notifier for submitting reviews.
final reviewsListProvider = FutureProvider.family<List<DocumentReview>, String>((ref, documentId) async {
  final repository = ref.read(hubRepositoryProvider);
  return await repository.getReviews(documentId);
});

// A simple provider for submitting reviews and invalidating the list
class ReviewSubmitter {
  final Ref _ref;
  ReviewSubmitter(this._ref);

  Future<void> submitReview({
    required String documentId,
    required String userId,
    required String userEmail,
    required int rating,
    String? comment,
  }) async {
    final repository = _ref.read(hubRepositoryProvider);
    await repository.submitReview(
      documentId: documentId,
      userId: userId,
      userEmail: userEmail,
      rating: rating,
      comment: comment,
    );
    // Invalidate the cached list to trigger a fresh fetch
    _ref.invalidate(reviewsListProvider(documentId));
  }
}

final reviewSubmitterProvider = Provider<ReviewSubmitter>((ref) {
  return ReviewSubmitter(ref);
});
