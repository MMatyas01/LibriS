import 'package:flutter/material.dart';

import '../services/review_service.dart';
import '../theme/app_colors.dart';
import '../widgets/book_cover.dart';

class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({
    super.key,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookCoverUrl,
  });

  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? bookCoverUrl;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final ReviewService _reviewService = ReviewService();
  final TextEditingController _textController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  int _rating = 0;
  Map<String, dynamic>? _existingReview;

  @override
  void initState() {
    super.initState();
    _loadExistingReview();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingReview() async {
    try {
      final Map<String, dynamic>? review =
          await _reviewService.getCurrentUserReviewForBook(widget.bookId);
      if (!mounted) return;

      setState(() {
        _existingReview = review;
        _rating = (review?['rating'] as num?)?.toInt() ?? 0;
        _textController.text = (review?['text'] as String? ?? '').trim();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(_readableError(error));
    }
  }

  Future<void> _saveReview() async {
    final String text = _textController.text.trim();

    if (_isSaving) return;
    if (_rating < 1 || _rating > 5) {
      _showMessage('Select a rating between 1 and 5 stars.');
      return;
    }
    if (text.isEmpty) {
      _showMessage('Write a short review before saving.');
      return;
    }
    if (text.length > 2000) {
      _showMessage('The review cannot be longer than 2000 characters.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      final Map<String, dynamic>? existingReview = _existingReview;
      if (existingReview == null) {
        await _reviewService.createReview(
          bookId: widget.bookId,
          rating: _rating,
          text: text,
        );
      } else {
        await _reviewService.updateReview(
          reviewId: (existingReview['id'] as String? ?? '').trim(),
          rating: _rating,
          text: text,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _readableError(Object error) {
    final String message = error.toString();
    if (message.contains('permission-denied')) {
      return 'You do not have permission to save this review.';
    }
    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }
    if (message.startsWith('Invalid argument(s): ')) {
      return message.replaceFirst('Invalid argument(s): ', '');
    }
    return 'Unable to save the review.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: Text(
          _existingReview == null ? 'Write a review' : 'Edit your review',
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, constraints) {
                  final bool isPortrait =
                      constraints.maxHeight >= constraints.maxWidth;
                  final double contentWidth =
                      constraints.maxWidth * (isPortrait ? 1.0 : 0.58);
                  final double horizontalPadding =
                      contentWidth * (isPortrait ? 0.055 : 0.025);
                  final double verticalGap = constraints.maxHeight * 0.022;

                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      verticalGap,
                      horizontalPadding,
                      constraints.maxHeight * 0.04,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: contentWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _BookPreview(
                              title: widget.bookTitle,
                              author: widget.bookAuthor,
                              coverUrl: widget.bookCoverUrl,
                            ),
                            SizedBox(height: verticalGap * 1.2),
                            Text(
                              'Your rating',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.charcoal,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            SizedBox(height: verticalGap * 0.45),
                            _StarRating(
                              rating: _rating,
                              enabled: !_isSaving,
                              onChanged: (rating) {
                                setState(() => _rating = rating);
                              },
                            ),
                            SizedBox(height: verticalGap),
                            TextField(
                              controller: _textController,
                              enabled: !_isSaving,
                              minLines: 5,
                              maxLines: 10,
                              maxLength: 2000,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                labelText: 'Your review',
                                hintText:
                                    'What did you think about this book?',
                                alignLabelWithHint: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            SizedBox(height: verticalGap * 0.65),
                            FilledButton.icon(
                              onPressed: _isSaving ? null : _saveReview,
                              icon: _isSaving
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.white,
                                      ),
                                    )
                                  : const Icon(Icons.rate_review_outlined),
                              label: Text(
                                _isSaving
                                    ? 'Saving...'
                                    : _existingReview == null
                                        ? 'Publish review'
                                        : 'Save changes',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _BookPreview extends StatelessWidget {
  const _BookPreview({
    required this.title,
    required this.author,
    required this.coverUrl,
  });

  final String title;
  final String author;
  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          BookCover(
            imageUrl: coverUrl,
            width: 72,
            borderRadius: 8,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  author,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StarRating extends StatelessWidget {
  const _StarRating({
    required this.rating,
    required this.enabled,
    required this.onChanged,
  });

  final int rating;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      children: List<Widget>.generate(5, (index) {
        final int value = index + 1;
        return IconButton(
          onPressed: enabled ? () => onChanged(value) : null,
          tooltip: '$value stars',
          iconSize: 36,
          icon: Icon(
            value <= rating ? Icons.star : Icons.star_border,
            color: AppColors.terracotta,
          ),
        );
      }),
    );
  }
}
