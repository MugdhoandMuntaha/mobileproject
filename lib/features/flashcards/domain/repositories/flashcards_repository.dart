import '../../domain/entities/flashcard_deck.dart';

abstract class FlashcardsRepository {
  Future<List<FlashcardDeck>> getDecks();
  Future<void> saveDeck(FlashcardDeck deck);
  Future<void> deleteDeck(String id);
}
