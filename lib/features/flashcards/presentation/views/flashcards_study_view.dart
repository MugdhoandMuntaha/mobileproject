import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/flashcard_deck.dart';
import '../../domain/entities/flashcard.dart';

class FlashcardsStudyView extends StatefulWidget {
  final FlashcardDeck deck;

  const FlashcardsStudyView({
    super.key,
    required this.deck,
  });

  @override
  State<FlashcardsStudyView> createState() => _FlashcardsStudyViewState();
}

class _FlashcardsStudyViewState extends State<FlashcardsStudyView> {
  int _currentIndex = 0;
  bool _isFinished = false;

  void _nextCard() {
    if (_currentIndex < widget.deck.cards.length - 1) {
      setState(() {
        _currentIndex++;
      });
    } else {
      setState(() {
        _isFinished = true;
      });
    }
  }

  void _prevCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
    }
  }

  void _restartStudy() {
    setState(() {
      _currentIndex = 0;
      _isFinished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final totalCards = widget.deck.cards.length;

    if (totalCards == 0) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.deck.title)),
        body: const Center(
          child: Text('This deck has no cards. Scan text to add cards to this deck.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deck.title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          child: _isFinished
              ? _buildSummaryScreen(colorScheme, totalCards)
              : _buildStudyScreen(colorScheme, totalCards),
        ),
      ),
    );
  }

  Widget _buildStudyScreen(ColorScheme colorScheme, int totalCards) {
    final card = widget.deck.cards[_currentIndex];
    final progress = (_currentIndex + 1) / totalCards;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Progress Indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Card ${_currentIndex + 1} of $totalCards',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              '${(progress * 100).toInt()}% Done',
              style: TextStyle(fontSize: 12, color: colorScheme.primary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceS),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.radiusS),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            minHeight: 8,
          ),
        ),
        
        const Spacer(),

        // The Flip Card itself
        // Note: we use ValueKey(_currentIndex) so that when index changes,
        // the card resets to the front side state.
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 480,
              maxHeight: 320,
            ),
            child: FlashcardWidget(
              key: ValueKey(_currentIndex),
              card: card,
            ),
          ),
        ),

        const Spacer(),

        // Controls
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Back Button
            IconButton.filledTonal(
              onPressed: _currentIndex > 0 ? _prevCard : null,
              icon: const Icon(Icons.arrow_back),
              iconSize: 28,
              padding: const EdgeInsets.all(12),
            ),
            
            // Helpful tip text
            const Text(
              'Tap card to flip',
              style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
            ),

            // Next Button
            IconButton.filled(
              onPressed: _nextCard,
              icon: Icon(
                _currentIndex == totalCards - 1 ? Icons.check : Icons.arrow_forward,
              ),
              iconSize: 28,
              padding: const EdgeInsets.all(12),
              style: IconButton.styleFrom(
                backgroundColor: _currentIndex == totalCards - 1 ? Colors.green : colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceM),
      ],
    );
  }

  Widget _buildSummaryScreen(ColorScheme colorScheme, int totalCards) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusL),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceXL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Celebration Icon
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceL),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_outlined,
                    size: 64,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceL),
                
                const Text(
                  'Deck Completed!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                
                Text(
                  'Outstanding job! You finished studying all $totalCards flashcards in this deck.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(height: AppConstants.spaceXL),

                // Action buttons
                ElevatedButton.icon(
                  onPressed: _restartStudy,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Study Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceS),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back to Decks'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Stateful Widget representing a single Flashcard that animates flips
class FlashcardWidget extends StatefulWidget {
  final Flashcard card;

  const FlashcardWidget({
    super.key,
    required this.card,
  });

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _showFront = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_showFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    setState(() {
      _showFront = !_showFront;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: _flipCard,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final double angle = _animation.value * math.pi;
          final bool isFront = angle < math.pi / 2;

          return Transform(
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001) // perspective
              ..rotateY(angle),
            alignment: Alignment.center,
            child: isFront
                ? _buildCardSide(
                    colorScheme: colorScheme,
                    isFront: true,
                    text: widget.card.front,
                  )
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildCardSide(
                      colorScheme: colorScheme,
                      isFront: false,
                      text: widget.card.back,
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildCardSide({
    required ColorScheme colorScheme,
    required bool isFront,
    required String text,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
      ),
      // Set distinct backgrounds for Front and Back side of cards
      color: isFront 
          ? colorScheme.primaryContainer 
          : colorScheme.surfaceContainerLow,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spaceL),
        alignment: Alignment.center,
        child: Column(
          children: [
            // Micro badge showing Side Indicator
            Align(
              alignment: Alignment.topRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isFront
                      ? colorScheme.primary.withValues(alpha: 0.15)
                      : colorScheme.onSurface.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isFront ? 'FRONT' : 'BACK',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: isFront ? colorScheme.primary : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const Spacer(),
            // Main card text content
            SelectableText(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isFront 
                        ? colorScheme.onPrimaryContainer 
                        : colorScheme.onSurface,
                  ),
            ),
            const Spacer(),
            // Tap clue icon
            Icon(
              Icons.flip_camera_android_outlined,
              size: 16,
              color: isFront 
                  ? colorScheme.onPrimaryContainer.withValues(alpha: 0.5) 
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}
