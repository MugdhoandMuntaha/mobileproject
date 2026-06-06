import 'flashcard.dart';

class FlashcardDeck {
  final String id;
  final String title;
  final DateTime createdAt;
  final List<Flashcard> cards;

  const FlashcardDeck({
    required this.id,
    required this.title,
    required this.createdAt,
    this.cards = const [],
  });

  FlashcardDeck copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    List<Flashcard>? cards,
  }) {
    return FlashcardDeck(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      cards: cards ?? this.cards,
    );
  }
}
