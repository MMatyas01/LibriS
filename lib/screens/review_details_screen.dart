import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/comment_card.dart';
import '../widgets/user_avatar.dart';

class ReviewDetailsScreen extends StatefulWidget {
  const ReviewDetailsScreen({
    super.key,
    required this.reviewId,
  });

  final String reviewId;

  @override
  State<ReviewDetailsScreen> createState() => _ReviewDetailsScreenState();
}

class _ReviewDetailsScreenState extends State<ReviewDetailsScreen> {
  final TextEditingController _commentController = TextEditingController();

  bool _isSendingComment = false;
  bool _isUpdatingLike = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike(bool isCurrentlyLiked) async {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || _isUpdatingLike) return;

    setState(() => _isUpdatingLike = true);

    try {
      final DocumentSnapshot<Map<String, dynamic>> userSnapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .get();
      final String visibility =
          (userSnapshot.data()?['accountVisibility'] as String? ?? 'private')
              .trim();

      if (visibility != 'public') {
        _showMessage(
          "You can't use this feature while your account is private.",
        );
        return;
      }

      await FirebaseFirestore.instance
          .collection('reviews')
          .doc(widget.reviewId)
          .update(<String, dynamic>{
        'likedBy': isCurrentlyLiked
            ? FieldValue.arrayRemove(<String>[currentUser.uid])
            : FieldValue.arrayUnion(<String>[currentUser.uid]),
      });
    } on FirebaseException catch (error) {
      _showMessage(
        error.code == 'permission-denied'
            ? 'You do not have permission to change this like.'
            : error.message ?? 'Unable to update the like.',
      );
    } catch (_) {
      _showMessage('Unable to update the like.');
    } finally {
      if (mounted) setState(() => _isUpdatingLike = false);
    }
  }

  Future<void> _sendComment() async {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String text = _commentController.text.trim();

    if (currentUser == null || _isSendingComment) return;
    if (text.isEmpty) {
      _showMessage('Write a comment before sending.');
      return;
    }
    if (text.length > 1000) {
      _showMessage('The comment cannot be longer than 1000 characters.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSendingComment = true);

    try {
      await FirebaseFirestore.instance
          .collection('review_comments')
          .add(<String, dynamic>{
        'reviewId': widget.reviewId,
        'userId': currentUser.uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'seenByReviewOwnerAt': null,
      });

      _commentController.clear();
    } on FirebaseException catch (error) {
      _showMessage(
        error.code == 'permission-denied'
            ? 'You do not have permission to publish this comment.'
            : error.message ?? 'Unable to publish the comment.',
      );
    } catch (_) {
      _showMessage('Unable to publish the comment.');
    } finally {
      if (mounted) setState(() => _isSendingComment = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _initials(String username) {
    final List<String> parts = username
        .trim()
        .split(RegExp(r'[\s._-]+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts.first.length >= 2) {
      return parts.first.substring(0, 2).toUpperCase();
    }
    return parts.isNotEmpty ? parts.first[0].toUpperCase() : 'AR';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(title: const Text('Review')),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('reviews')
              .doc(widget.reviewId)
              .snapshots(),
          builder: (context, reviewSnapshot) {
            if (reviewSnapshot.hasError) {
              return const Center(
                child: Text(
                  'Unable to load the review.',
                  style: TextStyle(color: AppColors.error),
                ),
              );
            }
            if (reviewSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!reviewSnapshot.hasData || !reviewSnapshot.data!.exists) {
              return const Center(child: Text('Review not found.'));
            }

            final Map<String, dynamic> review =
                reviewSnapshot.data!.data() ?? <String, dynamic>{};
            final String reviewUserId =
                (review['userId'] as String? ?? '').trim();
            final int rating = (review['rating'] as num?)?.toInt() ?? 0;
            final String reviewText =
                (review['text'] as String? ?? 'No review text provided.').trim();
            final List<dynamic> likedBy =
                review['likedBy'] as List<dynamic>? ?? <dynamic>[];
            final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
            final bool isLiked =
                currentUserId != null && likedBy.contains(currentUserId);

            return LayoutBuilder(
              builder: (context, constraints) {
                final bool isPortrait =
                    constraints.maxHeight >= constraints.maxWidth;
                final double contentWidth =
                    constraints.maxWidth * (isPortrait ? 1 : 0.58);
                final double horizontalPadding =
                    contentWidth * (isPortrait ? 0.055 : 0.025);

                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: contentWidth,
                    height: constraints.maxHeight,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        constraints.maxHeight * 0.025,
                        horizontalPadding,
                        constraints.maxHeight * 0.04,
                      ),
                      children: [
                        _ReviewHeader(
                          userId: reviewUserId,
                          rating: rating,
                          initialsBuilder: _initials,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          reviewText,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ReviewMetrics(
                          reviewId: widget.reviewId,
                          likeCount: likedBy.length,
                          isLiked: isLiked,
                          isUpdatingLike: _isUpdatingLike,
                          onLike: () => _toggleLike(isLiked),
                        ),
                        const Divider(height: 40),
                        Text(
                          'Comments',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                color: AppColors.charcoal,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 14),
                        _CommentComposer(
                          controller: _commentController,
                          isSending: _isSendingComment,
                          onSend: _sendComment,
                        ),
                        const SizedBox(height: 18),
                        _CommentsList(reviewId: widget.reviewId),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader({
    required this.userId,
    required this.rating,
    required this.initialsBuilder,
  });

  final String userId;
  final int rating;
  final String Function(String) initialsBuilder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (context, snapshot) {
        final Map<String, dynamic>? userData = snapshot.data?.data();
        final String username =
            (userData?['username'] as String? ?? 'Anonymous Reader').trim();
        final String profileImage =
            (userData?['profileImage'] as String? ?? '').trim();

        return Row(
          children: [
            UserAvatar(
              initials: initialsBuilder(username),
              radius: 22,
              imageUrl: profileImage.isEmpty ? null : profileImage,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            Wrap(
              spacing: 1,
              children: List<Widget>.generate(
                5,
                (index) => Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  color: AppColors.terracotta,
                  size: 18,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReviewMetrics extends StatelessWidget {
  const _ReviewMetrics({
    required this.reviewId,
    required this.likeCount,
    required this.isLiked,
    required this.isUpdatingLike,
    required this.onLike,
  });

  final String reviewId;
  final int likeCount;
  final bool isLiked;
  final bool isUpdatingLike;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: isUpdatingLike ? null : onLike,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                if (isUpdatingLike)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : AppColors.secondary,
                    size: 18,
                  ),
                const SizedBox(width: 5),
                Text(
                  '$likeCount likes',
                  style: TextStyle(
                    color: isLiked ? Colors.red : AppColors.secondary,
                    fontWeight: isLiked ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('review_comments')
              .where('reviewId', isEqualTo: reviewId)
              .snapshots(),
          builder: (context, snapshot) {
            return Text(
              '· ${snapshot.data?.docs.length ?? 0} comments',
              style: const TextStyle(color: AppColors.secondary),
            );
          },
        ),
      ],
    );
  }
}

class _CommentsList extends StatelessWidget {
  const _CommentsList({required this.reviewId});

  final String reviewId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('review_comments')
          .where('reviewId', isEqualTo: reviewId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load comments.',
            style: TextStyle(color: AppColors.error),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final List<QueryDocumentSnapshot<Map<String, dynamic>>> comments =
            snapshot.data?.docs.toList() ??
                <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        comments.sort((first, second) {
          final Timestamp? firstDate = first.data()['createdAt'] as Timestamp?;
          final Timestamp? secondDate = second.data()['createdAt'] as Timestamp?;
          return (firstDate?.millisecondsSinceEpoch ?? 0)
              .compareTo(secondDate?.millisecondsSinceEpoch ?? 0);
        });

        if (comments.isEmpty) {
          return const Text(
            'No comments yet.',
            style: TextStyle(
              color: AppColors.secondary,
              fontStyle: FontStyle.italic,
            ),
          );
        }

        return Column(
          children: comments.map((document) {
            return CommentCard(
              commentId: document.id,
              comment: document.data(),
              showActions: true,
            );
          }).toList(),
        );
      },
    );
  }
}

class _CommentComposer extends StatelessWidget {
  const _CommentComposer({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: !isSending,
            minLines: 1,
            maxLines: 4,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Write a comment...',
              counterText: '',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) {
              if (!isSending) onSend();
            },
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filled(
          onPressed: isSending ? null : onSend,
          tooltip: 'Send comment',
          icon: isSending
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Icon(Icons.send),
        ),
      ],
    );
  }
}
