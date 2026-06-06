import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/flashcard_model.dart';
import '../models/flashcard_deck_model.dart';

class FlashcardsLocalDataSource {
  final SupabaseClient _client = Supabase.instance.client;

  String get _userId => _client.auth.currentUser?.id ?? 'mock-user-123';

  Future<List<FlashcardDeckModel>> getDecks() async {
    // Fetch decks for user
    final List<dynamic> deckResponses = await _client
        .from('flashcard_decks')
        .select()
        .eq('userId', _userId)
        .order('createdAt', ascending: false);

    final List<FlashcardDeckModel> decks = [];
    for (var deckJson in deckResponses) {
      final String deckId = deckJson['id'] as String;
      
      // Fetch cards for this deck
      final List<dynamic> cardResponses = await _client
          .from('flashcards')
          .select()
          .eq('deckId', deckId);

      final cards = cardResponses
          .map((c) => FlashcardModel.fromMap(c as Map<String, dynamic>))
          .toList();

      decks.add(FlashcardDeckModel.fromMap(deckJson as Map<String, dynamic>, cards: cards));
    }
    return decks;
  }

  Future<void> saveDeck(FlashcardDeckModel deck) async {
    // Save/upsert deck info
    final deckMap = deck.toMap();
    deckMap['userId'] = _userId;
    await _client.from('flashcard_decks').upsert(deckMap);

    // Delete existing cards for this deck first
    await _client
        .from('flashcards')
        .delete()
        .eq('deckId', deck.id);

    // Insert new cards
    if (deck.cards.isNotEmpty) {
      final cardMaps = deck.cards.map((card) {
        final model = card is FlashcardModel ? card : FlashcardModel.fromEntity(card);
        return model.toMap();
      }).toList();
      await _client.from('flashcards').insert(cardMaps);
    }
  }

  Future<void> deleteDeck(String id) async {
    // Delete cards first
    await _client
        .from('flashcards')
        .delete()
        .eq('deckId', id);

    await _client
        .from('flashcard_decks')
        .delete()
        .eq('id', id)
        .eq('userId', _userId);
  }
}
