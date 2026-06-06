import '../../domain/entities/flashcard_deck.dart';
import 'flashcard_model.dart';

class FlashcardDeckModel extends FlashcardDeck {
  const FlashcardDeckModel({
    required super.id,
    required super.title,
    required super.createdAt,
    super.cards = const [],
  });

  factory FlashcardDeckModel.fromMap(Map<String, dynamic> map, {List<FlashcardModel> cards = const []}) {
    return FlashcardDeckModel(
      id: map['id'] as String,
      title: map['title'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      cards: cards,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FlashcardDeckModel.fromEntity(FlashcardDeck entity) {
    return FlashcardDeckModel(
      id: entity.id,
      title: entity.title,
      createdAt: entity.createdAt,
      cards: entity.cards.map((c) => FlashcardModel.fromEntity(c)).toList(),
    );
  }
}
