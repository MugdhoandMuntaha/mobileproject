import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/flashcard_deck.dart';
import '../controllers/flashcards_controller.dart';
import 'ocr_scanner_view.dart';
import 'flashcards_study_view.dart';

class FlashcardsDeckListView extends ConsumerWidget {
  const FlashcardsDeckListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDecks = ref.watch(flashcardsControllerProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: asyncDecks.when(
        data: (decks) {
          if (decks.isEmpty) {
            return _buildEmptyState(context, colorScheme);
          }
          return _buildDeckGrid(context, ref, decks, colorScheme);
        },
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceM),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: colorScheme.error, size: 48),
                const SizedBox(height: AppConstants.spaceS),
                Text(
                  'Error loading decks',
                  style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.error),
                ),
                const SizedBox(height: AppConstants.spaceS),
                Text(error.toString(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const OcrScannerView()),
          );
        },
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('New Deck via OCR'),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceL),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.card_membership_outlined,
                size: 72,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppConstants.spaceL),
            Text(
              'No Flashcard Decks Yet',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppConstants.spaceS),
            Text(
              'Capture handwritten class notes using your camera or paste a summary, and let AI build study flashcards instantly!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: AppConstants.spaceXL),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const OcrScannerView()),
                );
              },
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate with AI OCR'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceL,
                  vertical: AppConstants.spaceM,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckGrid(
    BuildContext context,
    WidgetRef ref,
    List<FlashcardDeck> decks,
    ColorScheme colorScheme,
  ) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 800 ? 4 : (width > 600 ? 3 : 2);

    return GridView.builder(
      padding: const EdgeInsets.all(AppConstants.spaceM),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: AppConstants.spaceM,
        mainAxisSpacing: AppConstants.spaceM,
        childAspectRatio: 1.1,
      ),
      itemCount: decks.length,
      itemBuilder: (context, index) {
        final deck = decks[index];
        final formattedDate = DateFormat.yMMMd().format(deck.createdAt);

        return Card(
          clipBehavior: Clip.antiAlias,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
          ),
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => FlashcardsStudyView(deck: deck),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceM),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Styled Mini Folder Icon with color variations
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(AppConstants.radiusS),
                        ),
                        child: Icon(
                          Icons.folder_zip_outlined,
                          size: 20,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                      // Delete deck action
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: colorScheme.error, size: 18),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => _confirmDelete(context, ref, deck),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Deck Title
                  Text(
                    deck.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Details
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${deck.cards.length} cards',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, FlashcardDeck deck) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Deck?'),
        content: Text('Are you sure you want to delete the deck "${deck.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              ref.read(flashcardsControllerProvider.notifier).deleteDeck(deck.id);
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
