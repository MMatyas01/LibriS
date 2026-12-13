// lib/screens/community_reviews_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/user_avatar.dart';
import 'review_details_screen.dart';

class CommunityReviewsScreen extends StatefulWidget {
  const CommunityReviewsScreen({super.key});

  @override
  State<CommunityReviewsScreen> createState() => _CommunityReviewsScreenState();
}

class _CommunityReviewsScreenState extends State<CommunityReviewsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  bool _isLoading = true;
  String? _errorMessage;
  List<_CommunityReview> _reviews = <_CommunityReview>[];

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final String? currentUserId = _firebaseAuth.currentUser?.uid;

    if (currentUserId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (mounted) setState(() => _isLoading = true);

    try {
      // 1. Lekérjük az összes publikus felhasználót
      final QuerySnapshot<Map<String, dynamic>> userSnapshot = await _firestore
          .collection('users')
          .where('accountVisibility', isEqualTo: 'public')
          .get();

      final Map<String, _CommunityReader> publicReaders =
          <String, _CommunityReader>{};

      for (final QueryDocumentSnapshot<Map<String, dynamic>> document
          in userSnapshot.docs) {
        final Map<String, dynamic> data = document.data();
        final String username =
            (data['username'] as String? ?? 'Reader').trim();
        final String profileImage =
            (data['profileImage'] as String? ?? '').trim();
        final Object? readingGoalValue = data['readingGoal'];

        publicReaders[document.id] = _CommunityReader(
          id: document.id,
          username: username.isEmpty ? 'Reader' : username,
          profileImage: profileImage,
          readingGoal:
              readingGoalValue is num ? readingGoalValue.toInt() : 0,
        );
      }

      // 2. Lekérjük az összes review-t
      final QuerySnapshot<Map<String, dynamic>> reviewSnapshot =
          await _firestore.collection('reviews').get();

      // 3. Rendezzük createdAt szerint csökkenő sorrendbe
      final List<QueryDocumentSnapshot<Map<String, dynamic>>> reviewDocuments =
          reviewSnapshot.docs.toList()
            ..sort((first, second) {
              final Timestamp? firstDate =
                  first.data()['createdAt'] as Timestamp?;
              final Timestamp? secondDate =
                  second.data()['createdAt'] as Timestamp?;

              return (secondDate?.millisecondsSinceEpoch ?? 0)
                  .compareTo(firstDate?.millisecondsSinceEpoch ?? 0);
            });

      // 4. Feldolgozzuk a review-ket (könyv cím, szerző adatok)
      final List<_CommunityReview> reviews = await Future.wait(
        reviewDocuments.map((document) async {
          final Map<String, dynamic> review = document.data();
          final String bookId =
              (review['bookId'] as String? ?? '').trim();
          final String authorId =
              (review['userId'] as String? ?? '').trim();

          String bookTitle = 'Unknown book';
          _CommunityReader? author = publicReaders[authorId];

          if (bookId.isNotEmpty) {
            final DocumentSnapshot<Map<String, dynamic>> bookSnapshot =
                await _firestore.collection('books').doc(bookId).get();
            final String loadedTitle =
                (bookSnapshot.data()?['title'] as String? ?? '').trim();

            if (loadedTitle.isNotEmpty) {
              bookTitle = loadedTitle;
            }
          }

          // Ha a szerző privát, de ő a bejelentkezett felhasználó,
          // akkor a saját adatait használjuk
          if (author == null && authorId == currentUserId) {
            final DocumentSnapshot<Map<String, dynamic>> ownSnapshot =
                await _firestore.collection('users').doc(authorId).get();
            final Map<String, dynamic>? ownData = ownSnapshot.data();

            if (ownData != null) {
              author = _CommunityReader(
                id: authorId,
                username:
                    (ownData['username'] as String? ?? 'Reader').trim(),
                profileImage:
                    (ownData['profileImage'] as String? ?? '').trim(),
                readingGoal: (ownData['readingGoal'] as num?)?.toInt() ?? 0,
              );
            }
          }

          return _CommunityReview(
            id: document.id,
            data: review,
            bookTitle: bookTitle,
            authorName: author?.username ?? 'Anonymous Reader',
            authorImage: author?.profileImage ?? '',
          );
        }),
      );

      if (!mounted) return;

      setState(() {
        _reviews = reviews;
        _isLoading = false;
      });
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _errorMessage = error.message ?? 'Unable to load reviews.';
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _errorMessage = 'An unexpected error occurred while loading reviews.';
    }
  }

  Future<void> _openReview(String reviewId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReviewDetailsScreen(reviewId: reviewId),
      ),
    );

    if (mounted) {
      await _loadReviews();
    }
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

    return parts.isNotEmpty ? parts.first[0].toUpperCase() : 'US';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('All reviews'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isPortrait =
                constraints.maxHeight >= constraints.maxWidth;
            final double contentWidth =
                constraints.maxWidth * (isPortrait ? 1.0 : 0.58);
            final double horizontalPadding =
                contentWidth * (isPortrait ? 0.055 : 0.025);
            final double verticalSpacing = constraints.maxHeight * 0.025;

            if (_isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (_errorMessage != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              );
            }

            if (_reviews.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No reviews yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondary),
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: _loadReviews,
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: contentWidth,
                  height: constraints.maxHeight,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      verticalSpacing,
                      horizontalPadding,
                      constraints.maxHeight * 0.04,
                    ),
                    itemCount: _reviews.length,
                    itemBuilder: (context, index) {
                      final review = _reviews[index];
                      return _CommunityReviewCard(
                        review: review,
                        initials: _initials(review.authorName),
                        onTap: () => _openReview(review.id),
                      );
                    },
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

class _CommunityReader {
  const _CommunityReader({
    required this.id,
    required this.username,
    required this.profileImage,
    required this.readingGoal,
  });

  final String id;
  final String username;
  final String profileImage;
  final int readingGoal;
}

class _CommunityReview {
  const _CommunityReview({
    required this.id,
    required this.data,
    required this.bookTitle,
    required this.authorName,
    required this.authorImage,
  });

  final String id;
  final Map<String, dynamic> data;
  final String bookTitle;
  final String authorName;
  final String authorImage;
}

class _CommunityReviewCard extends StatelessWidget {
  const _CommunityReviewCard({
    required this.review,
    required this.initials,
    required this.onTap,
  });

  final _CommunityReview review;
  final String initials;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final int rating = (review.data['rating'] as num?)?.toInt() ?? 0;
    final String title =
        (review.data['reviewTitle'] as String? ?? '').trim();
    final String body = (review.data['reviewBody'] as String? ??
            review.data['text'] as String? ??
            'No review text provided.')
        .trim();
    final List<dynamic> likedBy =
        review.data['likedBy'] as List<dynamic>? ?? <dynamic>[];
    final Timestamp? createdAt = review.data['createdAt'] as Timestamp?;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(
                  initials: initials,
                  radius: 18,
                  imageUrl:
                      review.authorImage.isEmpty ? null : review.authorImage,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.charcoal,
                          fontFamily: 'Arial',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${review.bookTitle} · ${_formatRelativeDate(createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontFamily: 'Arial',
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _RatingStars(rating: rating),
              ],
            ),
            const SizedBox(height: 14),
            if (title.isNotEmpty) ...[
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.charcoal,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              body,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.secondary,
                fontFamily: 'Arial',
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Metric(
                  icon: Icons.favorite_border,
                  text: '${likedBy.length}',
                ),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('review_comments')
                      .where('reviewId', isEqualTo: review.id)
                      .snapshots(),
                  builder: (context, snapshot) {
                    return _Metric(
                      icon: Icons.chat_bubble_outline,
                      text: '${snapshot.data?.docs.length ?? 0} comments',
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatRelativeDate(Timestamp? timestamp) {
    if (timestamp == null) {
      return 'Recently';
    }

    final Duration difference = DateTime.now().difference(timestamp.toDate());

    if (difference.inDays >= 365) {
      return '${difference.inDays ~/ 365}y ago';
    }
    if (difference.inDays >= 30) {
      return '${difference.inDays ~/ 30}mo ago';
    }
    if (difference.inDays >= 1) {
      return '${difference.inDays}d ago';
    }
    if (difference.inHours >= 1) {
      return '${difference.inHours}h ago';
    }
    if (difference.inMinutes >= 1) {
      return '${difference.inMinutes}m ago';
    }

    return 'Just now';
  }
}

class _RatingStars extends StatelessWidget {
  const _RatingStars({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => Icon(
          index < rating ? Icons.star : Icons.star_border,
          color: AppColors.terracotta,
          size: 16,
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: AppColors.forest),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.secondary,
            fontFamily: 'Arial',
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}