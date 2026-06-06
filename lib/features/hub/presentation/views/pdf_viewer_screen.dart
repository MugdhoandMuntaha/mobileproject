import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../controllers/reviews_controller.dart';

class PdfViewerScreen extends ConsumerStatefulWidget {
  final String url;
  final String title;
  final String? documentId;

  const PdfViewerScreen({
    super.key,
    required this.url,
    required this.title,
    this.documentId,
  });

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  String? _localPath;
  bool _isLoading = true;
  String? _errorMessage;

  // AI Copilot State
  final _chatController = TextEditingController();
  final _chatScrollController = ScrollController();
  final List<_ChatMessage> _chatMessages = [];
  bool _isAiThinking = false;

  // Review State
  final _reviewCommentController = TextEditingController();
  int _selectedRating = 5;
  bool _isSubmittingReview = false;

  @override
  void initState() {
    super.initState();
    _downloadFile();
  }

  @override
  void dispose() {
    _chatController.dispose();
    _chatScrollController.dispose();
    _reviewCommentController.dispose();
    super.dispose();
  }

  Future<void> _downloadFile() async {
    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(widget.url));
      final response = await request.close();

      if (response.statusCode == 200) {
        final List<int> bytes = [];
        await for (var chunk in response) {
          bytes.addAll(chunk);
        }

        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/${DateTime.now().millisecondsSinceEpoch}_temp.pdf');
        await file.writeAsBytes(bytes);

        setState(() {
          _localPath = file.path;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to fetch PDF from server (Status: ${response.statusCode})';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error caching PDF file: $e';
        _isLoading = false;
      });
    }
  }

  // ─────────────── AI COPILOT ───────────────

  Future<void> _sendChatMessage(StateSetter setSheetState) async {
    final question = _chatController.text.trim();
    if (question.isEmpty) return;

    setState(() {
      _chatMessages.add(_ChatMessage(text: question, isUser: true));
      _isAiThinking = true;
    });
    setSheetState(() {});
    _chatController.clear();
    _scrollChatToBottom();

    try {
      final gemini = ref.read(geminiServiceProvider);
      final response = await gemini.askCopilot(
        documentTitle: widget.title,
        question: question,
      );

      if (mounted) {
        setState(() {
          _chatMessages.add(_ChatMessage(text: response, isUser: false));
          _isAiThinking = false;
        });
        setSheetState(() {});
        _scrollChatToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _chatMessages.add(_ChatMessage(
            text: 'Sorry, I encountered an error: $e',
            isUser: false,
          ));
          _isAiThinking = false;
        });
        setSheetState(() {});
        _scrollChatToBottom();
      }
    }
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showAiCopilotSheet() {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (builderContext, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle Bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
                child: Row(
                  children: [
                    Icon(Icons.psychology_rounded, color: colorScheme.primary),
                    const SizedBox(width: AppConstants.spaceS),
                    Expanded(
                      child: Text(
                        'AI Study Copilot',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    if (_chatMessages.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _chatMessages.clear());
                          setSheetState(() {});
                        },
                        icon: const Icon(Icons.clear_all, size: 18),
                        label: const Text('Clear'),
                      ),
                  ],
                ),
              ),
              Divider(color: colorScheme.outlineVariant),
              // Chat Messages Area
              Expanded(
                child: _chatMessages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppConstants.spaceL),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 48,
                                color: colorScheme.primary.withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: AppConstants.spaceM),
                              Text(
                                'Ask me anything about\n"${widget.title}"',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: AppConstants.spaceL),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  _buildSuggestionChip(setSheetState, 'Summarize this document'),
                                  _buildSuggestionChip(setSheetState, 'Explain the key concepts'),
                                  _buildSuggestionChip(setSheetState, 'List the important formulas'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _chatScrollController,
                        padding: const EdgeInsets.all(AppConstants.spaceM),
                        itemCount: _chatMessages.length + (_isAiThinking ? 1 : 0),
                        itemBuilder: (ctx, index) {
                          if (index == _chatMessages.length && _isAiThinking) {
                            return _buildThinkingBubble(colorScheme);
                          }
                          return _buildChatBubble(_chatMessages[index], colorScheme);
                        },
                      ),
              ),
              // Input Area
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceS),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          decoration: InputDecoration(
                            hintText: 'Ask about your notes...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: colorScheme.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.spaceM,
                              vertical: AppConstants.spaceS,
                            ),
                          ),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendChatMessage(setSheetState),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceS),
                      IconButton.filled(
                        onPressed: _isAiThinking ? null : () => _sendChatMessage(setSheetState),
                        icon: const Icon(Icons.send_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestionChip(StateSetter setSheetState, String text) {
    final colorScheme = Theme.of(context).colorScheme;
    return ActionChip(
      label: Text(text, style: const TextStyle(fontSize: 12)),
      backgroundColor: colorScheme.primaryContainer,
      onPressed: () {
        _chatController.text = text;
        _sendChatMessage(setSheetState);
      },
    );
  }

  Widget _buildChatBubble(_ChatMessage msg, ColorScheme colorScheme) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.spaceS),
        padding: const EdgeInsets.all(AppConstants.spaceM),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: msg.isUser ? colorScheme.primary : colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: msg.isUser ? colorScheme.onPrimary : colorScheme.onSecondaryContainer,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildThinkingBubble(ColorScheme colorScheme) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.spaceS),
        padding: const EdgeInsets.all(AppConstants.spaceM),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppConstants.spaceS),
            Text(
              'Thinking...',
              style: TextStyle(
                color: colorScheme.onSecondaryContainer,
                fontStyle: FontStyle.italic,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────── REVIEWS ───────────────

  void _showReviewsSheet() {
    if (widget.documentId == null) return;
    final colorScheme = Theme.of(context).colorScheme;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (builderContext, setSheetState) {
          final reviewsAsync = ref.watch(reviewsListProvider(widget.documentId!));

          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Handle Bar
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber),
                      const SizedBox(width: AppConstants.spaceS),
                      Text(
                        'Peer Reviews',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: colorScheme.outlineVariant),

                // Reviews Content
                reviewsAsync.when(
                  loading: () => const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => Expanded(
                    child: Center(child: Text('Error loading reviews: $err')),
                  ),
                  data: (reviews) {
                    double avgRating = 0;
                    if (reviews.isNotEmpty) {
                      avgRating = reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
                    }

                    return Expanded(
                      child: Column(
                        children: [
                          // Average Rating Card
                          if (reviews.isNotEmpty)
                            Card(
                              margin: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
                              child: Padding(
                                padding: const EdgeInsets.all(AppConstants.spaceM),
                                child: Row(
                                  children: [
                                    Text(
                                      avgRating.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(width: AppConstants.spaceM),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: List.generate(5, (i) {
                                            return Icon(
                                              i < avgRating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                                              color: Colors.amber,
                                              size: 20,
                                            );
                                          }),
                                        ),
                                        Text(
                                          '${reviews.length} review${reviews.length == 1 ? '' : 's'}',
                                          style: TextStyle(
                                            color: colorScheme.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (reviews.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(AppConstants.spaceL),
                              child: Column(
                                children: [
                                  Icon(Icons.rate_review_outlined, size: 40, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                                  const SizedBox(height: AppConstants.spaceS),
                                  Text(
                                    'No reviews yet. Be the first to review!',
                                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          // Review List
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
                              itemCount: reviews.length,
                              itemBuilder: (ctx, index) {
                                final review = reviews[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: AppConstants.spaceS),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: colorScheme.primaryContainer,
                                      child: Text(
                                        review.userEmail.substring(0, 1).toUpperCase(),
                                        style: TextStyle(color: colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            review.userEmail,
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        ...List.generate(5, (i) => Icon(
                                          i < review.rating ? Icons.star_rounded : Icons.star_border_rounded,
                                          size: 14,
                                          color: Colors.amber,
                                        )),
                                      ],
                                    ),
                                    subtitle: review.comment != null && review.comment!.isNotEmpty
                                        ? Text(review.comment!, style: const TextStyle(fontSize: 12))
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Submit Review Section
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceM),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Star Rating Selector
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (i) {
                            return IconButton(
                              icon: Icon(
                                i < _selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                                color: Colors.amber,
                                size: 30,
                              ),
                              onPressed: () {
                                setState(() => _selectedRating = i + 1);
                                setSheetState(() {});
                              },
                            );
                          }),
                        ),
                        const SizedBox(height: AppConstants.spaceXS),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _reviewCommentController,
                                decoration: InputDecoration(
                                  hintText: 'Add a comment (optional)...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  filled: true,
                                  fillColor: colorScheme.surface,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppConstants.spaceM,
                                    vertical: AppConstants.spaceS,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppConstants.spaceS),
                            ElevatedButton(
                              onPressed: _isSubmittingReview
                                  ? null
                                  : () async {
                                      final user = Supabase.instance.client.auth.currentUser;
                                      if (user == null) {
                                        scaffoldMessenger.showSnackBar(
                                          const SnackBar(content: Text('You must be logged in to submit a review.')),
                                        );
                                        return;
                                      }

                                      setState(() => _isSubmittingReview = true);
                                      setSheetState(() {});

                                      try {
                                        await ref.read(reviewSubmitterProvider).submitReview(
                                              documentId: widget.documentId!,
                                              userId: user.id,
                                              userEmail: user.email ?? 'student@university.edu',
                                              rating: _selectedRating,
                                              comment: _reviewCommentController.text.trim().isEmpty
                                                  ? null
                                                  : _reviewCommentController.text.trim(),
                                            );
                                        _reviewCommentController.clear();
                                        if (mounted) {
                                          scaffoldMessenger.showSnackBar(
                                            const SnackBar(
                                              content: Text('Review submitted!'),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text('Failed to submit review: $e'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => _isSubmittingReview = false);
                                          setSheetState(() {});
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.primary,
                                foregroundColor: colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppConstants.spaceM,
                                  vertical: AppConstants.spaceM,
                                ),
                              ),
                              child: _isSubmittingReview
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Submit', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─────────────── BUILD ───────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          // AI Copilot Button
          IconButton(
            icon: const Icon(Icons.psychology_rounded),
            tooltip: 'AI Study Copilot',
            onPressed: _showAiCopilotSheet,
          ),
          // Reviews Button
          if (widget.documentId != null)
            IconButton(
              icon: const Icon(Icons.star_outline_rounded),
              tooltip: 'Peer Reviews',
              onPressed: _showReviewsSheet,
            ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Caching PDF for secure in-app viewing...',
                    style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.error, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              : PDFView(
                  filePath: _localPath,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: true,
                  pageFling: true,
                ),
    );
  }
}

// Simple chat message model
class _ChatMessage {
  final String text;
  final bool isUser;
  const _ChatMessage({required this.text, required this.isUser});
}
