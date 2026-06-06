import '../../domain/entities/flashcard_deck.dart';
import '../../domain/repositories/flashcards_repository.dart';
import '../datasources/flashcards_local_data_source.dart';
import '../models/flashcard_deck_model.dart';

class FlashcardsRepositoryImpl implements FlashcardsRepository {
  final FlashcardsLocalDataSource _localDataSource;

  FlashcardsRepositoryImpl(this._localDataSource);

  @override
  Future<List<FlashcardDeck>> getDecks() {
    return _localDataSource.getDecks();
  }

  @override
  Future<void> saveDeck(FlashcardDeck deck) {
    final deckModel = deck is FlashcardDeckModel
        ? deck
        : FlashcardDeckModel.fromEntity(deck);
    return _localDataSource.saveDeck(deckModel);
  }

  @override
  Future<void> deleteDeck(String id) {
    return _localDataSource.deleteDeck(id);
  }
}
