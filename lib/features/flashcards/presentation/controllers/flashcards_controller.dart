import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/flashcard_deck.dart';
import '../../domain/entities/flashcard.dart';
import '../../../../core/providers/app_providers.dart';

class FlashcardsController extends AsyncNotifier<List<FlashcardDeck>> {
  @override
  FutureOr<List<FlashcardDeck>> build() async {
    return _loadDecks();
  }

  Future<List<FlashcardDeck>> _loadDecks() async {
    final repository = ref.read(flashcardsRepositoryProvider);
    return await repository.getDecks();
  }

  Future<void> saveDeck({
    required String title,
    required List<Map<String, String>> cardsData,
  }) async {
    try {
      final String deckId = DateTime.now().millisecondsSinceEpoch.toString();
      
      final cards = cardsData.map((data) {
        return Flashcard(
          id: 'card_${DateTime.now().millisecondsSinceEpoch}_${cardsData.indexOf(data)}',
          deckId: deckId,
          front: data['front'] ?? '',
          back: data['back'] ?? '',
        );
      }).toList();

      final newDeck = FlashcardDeck(
        id: deckId,
        title: title,
        createdAt: DateTime.now(),
        cards: cards,
      );

      final repository = ref.read(flashcardsRepositoryProvider);
      await repository.saveDeck(newDeck);
      
      state = await AsyncValue.guard(() => _loadDecks());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteDeck(String id) async {
    try {
      final repository = ref.read(flashcardsRepositoryProvider);
      await repository.deleteDeck(id);
      
      state = await AsyncValue.guard(() => _loadDecks());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Provider for presentation layer UI usage
final flashcardsControllerProvider =
    AsyncNotifierProvider<FlashcardsController, List<FlashcardDeck>>(() {
  return FlashcardsController();
});
