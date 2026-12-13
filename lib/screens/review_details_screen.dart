import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_colors.dart';
import '../widgets/comment_card.dart';
import '../widgets/user_avatar.dart';

class ReviewDetailsScreen extends StatefulWidget {
  final String reviewId;

  const ReviewDetailsScreen({super.key, required this.reviewId});

  @override
  State<ReviewDetailsScreen> createState() => _ReviewDetailsScreenState();
}

class _ReviewDetailsScreenState extends State<ReviewDetailsScreen> {
  final GlobalKey _commentsSectionKey = GlobalKey();
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  
  bool _hasScrolled = false;
  bool _isSendingComment = false;

  @override
  void initState() {
    super.initState();
    _markCommentsAsSeen();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _markCommentsAsSeen() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final reviewDoc = await FirebaseFirestore.instance
          .collection('reviews')
          .doc(widget.reviewId)
          .get();
      
      if (!reviewDoc.exists) return;
      final reviewData = reviewDoc.data();
      
      if (reviewData?['userId'] != user.uid) return;

      final commentsSnapshot = await FirebaseFirestore.instance
          .collection('review_comments')
          .where('reviewId', isEqualTo: widget.reviewId)
          .get();

      final batch = FirebaseFirestore.instance.batch();
      bool hasChanges = false;

      for (final doc in commentsSnapshot.docs) {
        final data = doc.data();
        if (data['userId'] != user.uid && data['seenByReviewOwnerAt'] == null) {
          batch.update(doc.reference, {
            'seenByReviewOwnerAt': FieldValue.serverTimestamp(),
          });
          hasChanges = true;
        }
      }

      if (hasChanges) {
        await batch.commit();
      }
    } catch (e) {
      debugPrint('Error marking comments as seen: $e');
    }
  }

  Future<void> _submitComment() async {
    final String text = _commentController.text.trim();
    if (text.isEmpty || _isSendingComment) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    // Ellenőrizzük, hogy a felhasználó nem privát-e (opcionális, de a szabályok miatt jó)
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
    final accountVisibility = userDoc.data()?['accountVisibility'] ?? 'private';

    if (accountVisibility == 'private') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("You can't comment, your account is private."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    setState(() => _isSendingComment = true);

    try {
      await FirebaseFirestore.instance.collection('review_comments').add({
        'reviewId': widget.reviewId,
        'userId': currentUser.uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'seenByReviewOwnerAt': null, // Új komment, még senki sem látta
      });

      _commentController.clear();
      _commentFocusNode.unfocus();

      // Görgetés a legújabb kommenthez
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _commentsSectionKey.currentContext;
        if (context != null) {
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 300),
            alignment: 0.1,
            curve: Curves.easeInOut,
          );
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding comment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingComment = false);
    }
  }

  Future<void> _deleteReview() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review'),
        content: const Text('Are you sure you want to delete this review?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance.collection('reviews').doc(widget.reviewId).delete();
        if (mounted) {
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting review: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleLikeReview(bool isCurrentlyLiked) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
    final accountVisibility = userDoc.data()?['accountVisibility'] ?? 'private';

    if (accountVisibility == 'private') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("You can't use this feature, your account is private."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    final reviewRef = FirebaseFirestore.instance.collection('reviews').doc(widget.reviewId);

    try {
      if (isCurrentlyLiked) {
        await reviewRef.update({
          'likedBy': FieldValue.arrayRemove([currentUser.uid]),
        });
      } else {
        await reviewRef.update({
          'likedBy': FieldValue.arrayUnion([currentUser.uid]),
        });
      }
    } catch (e) {
      debugPrint('Error toggling like: $e');
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'[\s._-]+')).where((part) => part.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    if (parts.isNotEmpty && parts.first.length >= 2) return parts.first.substring(0, 2).toUpperCase();
    return parts.isNotEmpty ? parts.first[0].toUpperCase() : 'AR';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.charcoal),
        title: const Text(
          'Review',
          style: TextStyle(color: AppColors.charcoal, fontFamily: 'Serif', fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // Görgethető tartalom
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('reviews').doc(widget.reviewId).snapshots(),
              builder: (context, reviewSnapshot) {
                if (reviewSnapshot.hasError) {
                  return Center(child: Text('Error: ${reviewSnapshot.error}', style: const TextStyle(color: Colors.red)));
                }
                if (reviewSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!reviewSnapshot.hasData || !reviewSnapshot.data!.exists) {
                  return const Center(child: Text('Review not found.'));
                }

                final review = reviewSnapshot.data!.data() as Map<String, dynamic>;
                final userId = review['userId'] ?? '';
                final rating = (review['rating'] ?? 0) as int;
                final title = review['reviewTitle'] ?? '';
                final body = review['reviewBody'] ?? review['text'] ?? 'No review text provided.';
                final List likedBy = review['likedBy'] ?? [];
                final likesCount = likedBy.length;
                final isLiked = currentUserId != null && likedBy.contains(currentUserId);

                if (!_hasScrolled && currentUserId != null) {
                  FirebaseFirestore.instance
                      .collection('review_comments')
                      .where('reviewId', isEqualTo: widget.reviewId)
                      .where('userId', isEqualTo: currentUserId)
                      .limit(1)
                      .get()
                      .then((snapshot) {
                    if (snapshot.docs.isNotEmpty && mounted) {
                      setState(() => _hasScrolled = true);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        final context = _commentsSectionKey.currentContext;
                        if (context != null) {
                          Scrollable.ensureVisible(
                            context,
                            duration: const Duration(milliseconds: 300),
                            alignment: 0.1,
                            curve: Curves.easeInOut,
                          );
                        }
                      });
                    }
                  });
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // FŐ REVIEW FEJLÉCE
                      FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                        builder: (context, userSnapshot) {
                          String userName = 'Anonymous Reader';
                          String? profileImageBase64;

                          if (userSnapshot.hasData && userSnapshot.data!.exists && !userSnapshot.hasError) {
                            final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                            if (userData['accountVisibility'] == 'public' || userId == currentUserId) {
                              userName = userData['username'] ?? userData['email']?.split('@').first ?? 'Reader';
                              profileImageBase64 = userData['profileImage'] as String?;
                            }
                          }

                          return Row(
                            children: [
                              UserAvatar(
                                initials: _getInitials(userName),
                                radius: 20,
                                imageUrl: profileImageBase64,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              ),
                              if (currentUserId == userId)
                                IconButton(
                                  onPressed: _deleteReview,
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  tooltip: 'Delete review',
                                ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(5, (index) {
                                  return Icon(index < rating ? Icons.star : Icons.star_border, color: Colors.orange, size: 18);
                                }),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      if (title.isNotEmpty) ...[
                        Text(title, style: const TextStyle(fontFamily: 'Serif', fontWeight: FontWeight.bold, fontSize: 22, color: AppColors.charcoal)),
                        const SizedBox(height: 8),
                      ],
                      Text(body, style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.charcoal)),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _toggleLikeReview(isLiked),
                            child: Row(
                              children: [
                                Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? Colors.red : Colors.grey[600], size: 18),
                                const SizedBox(width: 4),
                                Text(
                                  '$likesCount likes',
                                  style: TextStyle(color: isLiked ? Colors.red : Colors.grey[600], fontWeight: isLiked ? FontWeight.bold : FontWeight.normal),
                                ),
                              ],
                            ),
                          ),
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance.collection('review_comments').where('reviewId', isEqualTo: widget.reviewId).snapshots(),
                            builder: (context, commentsSnapshot) {
                              if (commentsSnapshot.hasError) {
                                return Text(' · Error loading comments', style: TextStyle(color: Colors.red[300]));
                              }
                              int commentsCount = 0;
                              if (commentsSnapshot.hasData) commentsCount = commentsSnapshot.data!.docs.length;
                              return Text(' · $commentsCount comments', style: TextStyle(color: Colors.grey[600]));
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 40),

                      // KOMMENTEK
                      Column(
                        key: _commentsSectionKey,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Serif', color: AppColors.charcoal)),
                          const SizedBox(height: 16),

                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('review_comments')
                                .where('reviewId', isEqualTo: widget.reviewId)
                                .orderBy('createdAt', descending: false)
                                .snapshots(),
                            builder: (context, commentsSnapshot) {
                              if (commentsSnapshot.hasError) {
                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  color: Colors.red.withValues(alpha: 0.1),
                                  child: Text(
                                    'Error loading comments: ${commentsSnapshot.error}',
                                    style: const TextStyle(color: Colors.red, fontSize: 12),
                                  ),
                                );
                              }

                              if (commentsSnapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              if (!commentsSnapshot.hasData || commentsSnapshot.data!.docs.isEmpty) {
                                return const Text('No comments yet.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic));
                              }

                              return ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: commentsSnapshot.data!.docs.length,
                                itemBuilder: (context, index) {
                                  final doc = commentsSnapshot.data!.docs[index];
                                  final commentData = doc.data() as Map<String, dynamic>;

                                  return CommentCard(
                                    commentId: doc.id,
                                    comment: commentData,
                                    showActions: true,
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                );
              },
            ),
          ),
          
          // KOMMENTELŐ SÁV (Fix az alján)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                      enabled: !_isSendingComment,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Write a comment...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(24)),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      maxLines: 3,
                      minLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSendingComment ? null : _submitComment,
                    icon: _isSendingComment
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}