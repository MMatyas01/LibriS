// lib/screens/community_screen.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/reading_circle_service.dart';
import '../services/user_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/user_avatar.dart';
import 'chat_screen.dart';
import 'messages_screen.dart';
import 'privacy_settings_screen.dart';
import 'reading_circle_details_screen.dart';
import 'reading_circles_screen.dart';
import 'review_details_screen.dart';
import 'community_reviews_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final UserSearchService _userSearchService = UserSearchService();
  final ReadingCircleService _circleService = ReadingCircleService();
  final TextEditingController _searchController = TextEditingController();

  Timer? _searchDebounce;
  bool _isLoading = true;
  bool _isSearching = false;
  bool _showAllReaders = false;
  String? _errorMessage;

  bool _isUserPublic = true;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSubscription;

  List<_CommunityReader> _readers = <_CommunityReader>[];
  List<_CommunityReview> _reviews = <_CommunityReview>[];
  List<Map<String, dynamic>> _circles = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _searchResults = <Map<String, dynamic>>[];

  final GlobalKey _searchBarKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _listenToUserVisibility();
    _loadCommunity();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _userSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _listenToUserVisibility() {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    _userSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;

      final isPublic = snapshot.data()?['accountVisibility'] != 'private';

      if (mounted && isPublic != _isUserPublic) {
        setState(() {
          _isUserPublic = isPublic;
        });

        if (isPublic) {
          _loadCommunity();
        }
      }
    });
  }

  Future<void> _loadCommunity() async {
    final String? currentUserId = _firebaseAuth.currentUser?.uid;

    if (currentUserId == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final userDoc = await _firestore.collection('users').doc(currentUserId).get();
      final isPublic = userDoc.data()?['accountVisibility'] != 'private';

      if (!isPublic) {
        if (mounted) {
          setState(() {
            _isUserPublic = false;
            _isLoading = false;
          });
        }
        return;
      }

      final List<dynamic> results = await Future.wait<dynamic>([
        _firestore.collection('users').limit(30).get(),
        _firestore.collection('reviews').get(),
        _circleService.getAllCircles(),
      ]);

      final QuerySnapshot<Map<String, dynamic>> userSnapshot =
          results[0] as QuerySnapshot<Map<String, dynamic>>;
      final QuerySnapshot<Map<String, dynamic>> reviewSnapshot =
          results[1] as QuerySnapshot<Map<String, dynamic>>;
      final List<Map<String, dynamic>> circles =
          results[2] as List<Map<String, dynamic>>;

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

      final List<_CommunityReader> readers = publicReaders.values
          .where((reader) => reader.id != currentUserId)
          .toList()
        ..sort(
          (first, second) => first.username
              .toLowerCase()
              .compareTo(second.username.toLowerCase()),
        );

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

      // MÓDOSÍTVA: Csak az első 3 review-t dolgozzuk fel a fő képernyőn
      final List<_CommunityReview> reviews = await Future.wait(
        reviewDocuments.take(3).map((document) async {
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

          // VISSZAÁLLÍTVA: Anonymous Reader kezelés
          return _CommunityReview(
            id: document.id,
            data: review,
            bookTitle: bookTitle,
            authorName: author?.username ?? 'Anonymous Reader',
            authorImage: author?.profileImage ?? '',
          );
        }),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _isUserPublic = true;
        _readers = readers;
        _reviews = reviews; // Csak 3 review
        _circles = circles.take(3).toList();
        _isLoading = false;
      });
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isLoading = false);
      _showMessage(error.message ?? 'Unable to load the community.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() => _isLoading = false);
      _showMessage('Error loading community: $e');
    }
  }

  Future<void> _searchReaders() async {
    final String query = _searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        _searchResults = <Map<String, dynamic>>[];
        _errorMessage = null;
      });
      return;
    }

    if (query.length < 2) {
      setState(() {
        _searchResults = <Map<String, dynamic>>[];
        _errorMessage = 'Enter at least 2 characters.';
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });

    try {
      final List<Map<String, dynamic>> results =
          await _userSearchService.searchByUsername(query);

      if (!mounted) {
        return;
      }

      setState(() => _searchResults = results);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to search for readers.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final String query = value.trim();

    setState(() {
      if (query.length < 2) {
        _searchResults = <Map<String, dynamic>>[];
        _errorMessage = null;
      }
    });

    if (query.length < 2) {
      return;
    }

    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      _searchReaders,
    );
  }

  Future<void> _openMessages() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const MessagesScreen(),
      ),
    );
  }

  Future<void> _openChat({
    required String userId,
    required String username,
    required String profileImage,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          otherUserId: userId,
          otherUsername: username,
          otherProfileImage: profileImage,
        ),
      ),
    );
    _searchController.clear();
    setState(() {
      _searchResults = <Map<String, dynamic>>[];
    });
  }

  Future<void> _openReadingCircles() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const ReadingCirclesScreen(),
      ),
    );

    if (mounted) {
      await _loadCommunity();
    }
  }

  Future<void> _openCircle(Map<String, dynamic> circle) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReadingCircleDetailsScreen(
          circleId: (circle['id'] as String? ?? '').trim(),
        ),
      ),
    );

    if (mounted) {
      await _loadCommunity();
    }
  }

  Future<void> _openReview(String reviewId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReviewDetailsScreen(reviewId: reviewId),
      ),
    );

    if (mounted) {
      await _loadCommunity();
    }
  }

  // ÚJ: Az összes review megnyitása a külön képernyőn
  Future<void> _openAllReviews() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const CommunityReviewsScreen(),
      ),
    );

    if (mounted) {
      await _loadCommunity();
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  double _calculateReaderListHeight(double maxHeight, int itemCount) {
    const double itemHeight = 90.0;
    final double contentHeight = itemCount * itemHeight;
    final double maxListHeight = maxHeight * 0.4;
    return contentHeight < maxListHeight ? contentHeight : maxListHeight;
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoading && !_isUserPublic) {
      return Scaffold(
        backgroundColor: AppColors.ivory,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your account is private',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.charcoal,
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Switch to a public account to access the Community, find readers, and share reviews.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.secondary,
                          height: 1.4,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PrivacySettingsScreen(),
                        ),
                      );
                      if (mounted) _loadCommunity();
                    },
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Go to Privacy Settings'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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

    final bool isSearchMode = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isPortrait =
                constraints.maxHeight >= constraints.maxWidth;
            final double widthFactor = isPortrait ? 1 : 0.58;
            final double horizontalPadding =
                constraints.maxWidth * (isPortrait ? 0.055 : 0.025);
            final List<_CommunityReader> visibleReaders =
                _showAllReaders ? _readers : _readers.take(3).toList();

            if (_isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return RefreshIndicator(
              onRefresh: _loadCommunity,
              child: Stack(
                children: [
                  SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      constraints.maxHeight * 0.025,
                      horizontalPadding,
                      constraints.maxHeight * 0.04,
                    ),
                    child: Center(
                      child: FractionallySizedBox(
                        widthFactor: widthFactor,
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _CommunityHeader(onMessages: _openMessages),
                          SizedBox(height: constraints.maxHeight * 0.025),
                          KeyedSubtree(
                            key: _searchBarKey,
                            child: TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              autocorrect: false,
                              decoration: InputDecoration(
                                hintText: 'Search by username',
                                prefixIcon: const Icon(Icons.search),
                                errorText: _errorMessage,
                              ),
                              onChanged: _onSearchChanged,
                              onSubmitted: (_) => _searchReaders(),
                            ),
                          ),
                          SizedBox(height: constraints.maxHeight * 0.03),
                          _SectionTitle(
                            title: 'Find your people',
                            actionText: _readers.length > 3
                                ? (_showAllReaders ? 'Show less' : 'See all')
                                : null,
                            onAction: _readers.length > 3
                                ? () {
                                    setState(() {
                                      _showAllReaders = !_showAllReaders;
                                    });
                                  }
                                : null,
                          ),
                          SizedBox(height: constraints.maxHeight * 0.012),
                          if (visibleReaders.isEmpty)
                            const _EmptyCard(
                              icon: Icons.people_outline,
                              title: 'No readers yet',
                              description:
                                  'Readers will appear here when they join.',
                            )
                          else
                            SizedBox(
                              height: _calculateReaderListHeight(
                                constraints.maxHeight,
                                visibleReaders.length,
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: visibleReaders.length,
                                itemBuilder: (context, index) {
                                  final reader = visibleReaders[index];
                                  return _ReaderCard(
                                    username: reader.username,
                                    profileImage: reader.profileImage,
                                    initials: _initials(reader.username),
                                    readingGoal: reader.readingGoal,
                                    onMessage: () => _openChat(
                                      userId: reader.id,
                                      username: reader.username,
                                      profileImage: reader.profileImage,
                                    ),
                                  );
                                },
                              ),
                            ),
                          SizedBox(height: constraints.maxHeight * 0.025),
                          _SectionTitle(
                            title: 'Reading circles',
                            actionText: 'See all',
                            onAction: _openReadingCircles,
                          ),
                          SizedBox(height: constraints.maxHeight * 0.012),
                          if (_circles.isEmpty)
                            _ReadingCirclesEmptyCard(
                              onOpen: _openReadingCircles,
                            )
                          else
                            ..._circles.map(
                              (circle) => _CommunityCircleCard(
                                circle: circle,
                                onTap: () => _openCircle(circle),
                              ),
                            ),
                          SizedBox(height: constraints.maxHeight * 0.025),
                          // MÓDOSÍTVA: "See all" gomb a review-khoz
                          _SectionTitle(
                            title: 'Between the pages',
                            actionText: 'See all',
                            onAction: _openAllReviews, // ÚJ
                          ),
                          SizedBox(height: constraints.maxHeight * 0.012),
                          if (_reviews.isEmpty)
                            const _EmptyCard(
                              icon: Icons.rate_review_outlined,
                              title: 'No reviews yet',
                              description:
                                  'Reviews will appear here when readers post them.',
                            )
                          else
                            ..._reviews.map(
                              (review) => _CommunityReviewCard(
                                review: review,
                                initials: _initials(review.authorName),
                                onTap: () => _openReview(review.id),
                              ),
                            ),
                        ],
                      ),
                      ),
                    ),
                  ),
                  if (isSearchMode && _searchController.text.trim().isNotEmpty)
                    Positioned(
                      top: _getSearchBarBottomOffset(constraints),
                      left: horizontalPadding + (constraints.maxWidth * (1 - widthFactor) / 2),
                      right: horizontalPadding + (constraints.maxWidth * (1 - widthFactor) / 2),
                      child: Material(
                        elevation: 8,
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.transparent,
                        child: _SearchDropdown(
                          results: _searchResults,
                          isSearching: _isSearching,
                          maxHeight: constraints.maxHeight,
                          initials: _initials,
                          onTap: (user) => _openChat(
                            userId: (user['id'] as String? ?? '').trim(),
                            username: (user['username'] as String? ?? '').trim(),
                            profileImage: (user['profileImage'] as String? ?? '').trim(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  double _getSearchBarBottomOffset(BoxConstraints constraints) {
    final RenderBox? renderBox = _searchBarKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return constraints.maxHeight * 0.025 + 56 + constraints.maxHeight * 0.025;
    }
    final double searchBarHeight = renderBox.size.height;
    final double topPadding = constraints.maxHeight * 0.025;
    final double headerHeight = 40;
    return topPadding + headerHeight + topPadding + searchBarHeight + 8;
  }
}

// A _SearchDropdown widget (változatlan)
class _SearchDropdown extends StatelessWidget {
  const _SearchDropdown({
    required this.results,
    required this.isSearching,
    required this.maxHeight,
    required this.initials,
    required this.onTap,
  });

  final List<Map<String, dynamic>> results;
  final bool isSearching;
  final double maxHeight;
  final String Function(String) initials;
  final void Function(Map<String, dynamic>) onTap;

  @override
  Widget build(BuildContext context) {
    final double listHeight = (results.length * 70.0).clamp(60.0, maxHeight * 0.35);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.inputBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: isSearching
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Searching...'),
                ],
              ),
            )
          : results.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Text(
                    'No reader found.',
                    style: TextStyle(color: AppColors.secondary),
                  ),
                )
              : SizedBox(
                  height: listHeight,
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final user = results[index];
                      final username =
                          (user['username'] as String? ?? '').trim();
                      final profileImage =
                          (user['profileImage'] as String? ?? '').trim();

                      return ListTile(
                        dense: true,
                        leading: UserAvatar(
                          initials: initials(username),
                          radius: 18,
                          imageUrl: profileImage.isEmpty ? null : profileImage,
                        ),
                        title: Text(
                          username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(
                          Icons.chat_bubble_outline,
                          size: 18,
                          color: AppColors.forest,
                        ),
                        onTap: () => onTap(user),
                      );
                    },
                  ),
                ),
    );
  }
}

// ... (a többi segédosztály változatlan: _CommunityReader, _CommunityReview, _CommunityHeader, _SectionTitle, _ReaderCard, _CommunityCircleCard, _ReadingCirclesEmptyCard, _CommunityReviewCard, _RatingStars, _Metric, _EmptyCard)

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

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({required this.onMessages});

  final VoidCallback onMessages;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Community',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
        IconButton(
          onPressed: onMessages,
          tooltip: 'Open messages',
          icon: const Icon(
            Icons.chat_bubble_outline,
            color: AppColors.forest,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.actionText,
    required this.onAction,
  });

  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
        if (actionText != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionText!),
          ),
      ],
    );
  }
}

class _ReaderCard extends StatelessWidget {
  const _ReaderCard({
    required this.username,
    required this.profileImage,
    required this.initials,
    required this.readingGoal,
    required this.onMessage,
  });

  final String username;
  final String profileImage;
  final String initials;
  final int? readingGoal;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final String description = readingGoal == null || readingGoal == 0
        ? 'Reader'
        : 'Reading goal: $readingGoal books';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          UserAvatar(
            initials: initials,
            radius: 23,
            imageUrl: profileImage.isEmpty ? null : profileImage,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontFamily: 'Arial',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontFamily: 'Arial',
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMessage,
            tooltip: 'Message reader',
            icon: const Icon(
              Icons.chat_bubble_outline,
              color: AppColors.forest,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommunityCircleCard extends StatelessWidget {
  const _CommunityCircleCard({
    required this.circle,
    required this.onTap,
  });

  final Map<String, dynamic> circle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: AppColors.sage,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.groups_outlined,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (circle['name'] as String? ?? 'Reading circle').trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.charcoal,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      (circle['genre'] as String? ?? '').trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if ((circle['description'] as String? ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        (circle['description'] as String? ?? '').trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: AppColors.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingCirclesEmptyCard extends StatelessWidget {
  const _ReadingCirclesEmptyCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.groups_outlined,
            size: 38,
            color: AppColors.forest,
          ),
          const SizedBox(height: 10),
          Text(
            'Find your reading circle',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Join a circle or create a new group for readers with similar interests.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Explore circles'),
          ),
        ],
      ),
    );
  }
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

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.forest),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondary,
              fontFamily: 'Arial',
            ),
          ),
        ],
      ),
    );
  }
}