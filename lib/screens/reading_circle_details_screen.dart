// lib/screens/reading_circle_details_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/reading_circle_service.dart';
import '../theme/app_colors.dart';
import '../widgets/book_cover.dart';
import '../widgets/user_avatar.dart';
import 'circle_chat_screen.dart';
import 'edit_reading_circle_screen.dart';

class ReadingCircleDetailsScreen extends StatefulWidget {
  const ReadingCircleDetailsScreen({
    super.key,
    required this.circleId,
  });

  final String circleId;

  @override
  State<ReadingCircleDetailsScreen> createState() =>
      _ReadingCircleDetailsScreenState();
}

class _ReadingCircleDetailsScreenState
    extends State<ReadingCircleDetailsScreen> {
  final ReadingCircleService _circleService = ReadingCircleService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;
  bool _isChangingMembership = false;
  Map<String, dynamic>? _circle;
  Map<String, dynamic>? _membership;
  List<Map<String, dynamic>> _members = <Map<String, dynamic>>[];
  Map<String, dynamic>? _activeBook;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      final Map<String, dynamic>? circle =
          await _circleService.getCircle(widget.circleId);
      if (circle == null) {
        throw StateError('The reading circle does not exist.');
      }

      Map<String, dynamic>? membership;
      try {
        membership =
            await _circleService.getCurrentUserMembership(circle['id'] as String);
      } on FirebaseException {
        membership = null;
      }

      final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (membership == null &&
          currentUserId != null &&
          circle['ownerId'] == currentUserId) {
        membership = {
          'id': _circleService.membershipDocumentId(
            circleId: circle['id'] as String,
            userId: currentUserId,
          ),
          'circleId': circle['id'],
          'userId': currentUserId,
          'role': 'owner',
          'joinedAt': circle['createdAt'],
        };
      }

      List<Map<String, dynamic>> loadedMembers = <Map<String, dynamic>>[];
      try {
        if (circle['isPublic'] as bool? ?? false || membership != null) {
          loadedMembers = await _circleService.getCircleMembers(circle['id'] as String);
        }
      } on FirebaseException {
        loadedMembers = <Map<String, dynamic>>[];
      }

      if (membership != null &&
          !loadedMembers.any((member) => member['userId'] == membership!['userId'])) {
        loadedMembers.add(membership);
      }

      final List<Map<String, dynamic>> members = await Future.wait(
        loadedMembers.map(_buildMemberView),
      );

      Map<String, dynamic>? activeBook;
      if (circle['activeBookId'] != null) {
        final DocumentSnapshot<Map<String, dynamic>> bookSnapshot =
            await _firestore
                .collection('books')
                .doc(circle['activeBookId'] as String)
                .get();
        final Map<String, dynamic>? data = bookSnapshot.data();
        if (data != null) {
          activeBook = {
            'title': (data['title'] as String? ?? 'Unknown book').trim(),
            'author': (data['author'] as String? ?? 'Unknown author').trim(),
            'coverUrl': (data['coverUrl'] as String? ?? '').trim(),
          };
        }
      }

      if (!mounted) return;
      setState(() {
        _circle = circle;
        _membership = membership;
        _members = members;
        _activeBook = activeBook;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(_readableError(error));
    }
  }

  Future<Map<String, dynamic>> _buildMemberView(Map<String, dynamic> member) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _firestore.collection('users').doc(member['userId'] as String).get();
      final Map<String, dynamic>? data = snapshot.data();
      return {
        'member': member,
        'username': (data?['username'] as String? ?? 'Reader').trim(),
        'profileImage': (data?['profileImage'] as String? ?? '').trim(),
      };
    } catch (_) {
      return {
        'member': member,
        'username': 'Reader',
        'profileImage': '',
      };
    }
  }

  Future<void> _joinCircle() async {
    final Map<String, dynamic>? circle = _circle;
    if (circle == null || _isChangingMembership) return;
    setState(() => _isChangingMembership = true);

    try {
      await _circleService.joinCircle(circle['id'] as String);
      if (!mounted) return;
      _showMessage('You joined ${circle['name']}.');
      await _loadDetails();
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    } finally {
      if (mounted) setState(() => _isChangingMembership = false);
    }
  }

  Future<void> _leaveCircle() async {
    final Map<String, dynamic>? circle = _circle;
    if (circle == null || _isChangingMembership) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave reading circle'),
        content: Text('Leave ${circle['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isChangingMembership = true);

    try {
      await _circleService.leaveCircle(circle['id'] as String);
      if (!mounted) return;
      _showMessage('You left ${circle['name']}.');
      await _loadDetails();
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    } finally {
      if (mounted) setState(() => _isChangingMembership = false);
    }
  }

  Future<void> _openEditCircle() async {
    final Map<String, dynamic>? circle = _circle;
    if (circle == null || _membership?['role'] != 'owner') return;

    final bool? wasUpdated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EditReadingCircleScreen(circle: circle),
      ),
    );

    if (wasUpdated == true && mounted) {
      _showMessage('Reading circle updated.');
      await _loadDetails();
    }
  }

  Future<void> _openChat() async {
    final Map<String, dynamic>? circle = _circle;
    if (circle == null || _membership == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CircleChatScreen(
          circleId: circle['id'] as String,
          circleName: circle['name'] as String? ?? 'Reading circle',
        ),
      ),
    );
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

  String _roleLabel(String role) {
    switch (role) {
      case 'owner':
        return 'Owner';
      case 'moderator':
        return 'Moderator';
      default:
        return 'Member';
    }
  }

  String _readableError(Object error) {
    final String message = error.toString();
    if (message.contains('permission-denied')) {
      return 'You do not have permission to access this reading circle.';
    }
    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }
    return 'Unable to load the reading circle.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? circle = _circle;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Reading circle'),
        actions: [
          if (_membership?['role'] == 'owner')
            IconButton(
              onPressed: _openEditCircle,
              tooltip: 'Edit reading circle',
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : circle == null
                ? const Center(child: Text('Reading circle not found.'))
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final bool isWide =
                          constraints.maxWidth > constraints.maxHeight;
                      final double widthFactor = isWide ? 0.62 : 1;
                      final double horizontalPadding =
                          constraints.maxWidth * (isWide ? 0.025 : 0.055);
                      final double verticalGap =
                          constraints.maxHeight * 0.022;

                      return RefreshIndicator(
                        onRefresh: _loadDetails,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            verticalGap,
                            horizontalPadding,
                            constraints.maxHeight * 0.05,
                          ),
                          child: Center(
                            child: FractionallySizedBox(
                              widthFactor: widthFactor,
                              child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _CircleHeader(circle: circle),
                                SizedBox(height: verticalGap),
                                Text(
                                  (circle['description'] as String? ?? '').trim().isEmpty
                                      ? 'No description provided.'
                                      : (circle['description'] as String).trim(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(
                                        color: AppColors.secondary,
                                        height: 1.45,
                                      ),
                                ),
                                SizedBox(height: verticalGap),
                                if (_activeBook != null) ...[
                                  Text(
                                    'Currently reading',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          color: AppColors.charcoal,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  SizedBox(height: verticalGap * 0.5),
                                  _ActiveBookCard(book: _activeBook!),
                                  SizedBox(height: verticalGap),
                                ],
                                if (_membership == null)
                                  FilledButton.icon(
                                    onPressed:
                                        (circle['isPublic'] as bool? ?? false) &&
                                                !_isChangingMembership
                                            ? _joinCircle
                                            : null,
                                    icon: _isChangingMembership
                                        ? const SizedBox.square(
                                            dimension: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.white,
                                            ),
                                          )
                                        : const Icon(Icons.group_add_outlined),
                                    label: Text(
                                      (circle['isPublic'] as bool? ?? false)
                                          ? 'Join reading circle'
                                          : 'Invitation required',
                                    ),
                                  )
                                else ...[
                                  FilledButton.icon(
                                    onPressed: _openChat,
                                    icon: const Icon(Icons.forum_outlined),
                                    label: const Text('Open group chat'),
                                  ),
                                  if (_membership?['role'] != 'owner') ...[
                                    SizedBox(height: verticalGap * 0.5),
                                    OutlinedButton.icon(
                                      onPressed: _isChangingMembership
                                          ? null
                                          : _leaveCircle,
                                      icon: const Icon(Icons.logout),
                                      label: const Text('Leave circle'),
                                    ),
                                  ],
                                ],
                                SizedBox(height: verticalGap * 1.2),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Members',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              color: AppColors.charcoal,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      '${_members.length}',
                                      style: const TextStyle(
                                        color: AppColors.forest,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: verticalGap * 0.5),
                                if (_members.isEmpty)
                                  const _InformationCard(
                                    text: 'Member information is not available.',
                                  )
                                else
                                  ..._members.map(
                                    (view) => _MemberCard(
                                      username: view['username'] as String? ?? 'Reader',
                                      profileImage: view['profileImage'] as String? ?? '',
                                      initials: _initials(view['username'] as String? ?? 'Reader'),
                                      role: _roleLabel((view['member'] as Map<String, dynamic>)['role'] as String? ?? 'member'),
                                    ),
                                  ),
                              ],
                            ),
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

class _CircleHeader extends StatelessWidget {
  const _CircleHeader({required this.circle});
  final Map<String, dynamic> circle;

  @override
  Widget build(BuildContext context) {
    final String name = (circle['name'] as String? ?? 'Reading circle').trim();
    final String genre = (circle['genre'] as String? ?? '').trim();
    final bool isPublic = circle['isPublic'] as bool? ?? false;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: AppColors.sage,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.groups_outlined,
            color: AppColors.forest,
            size: 28,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.charcoal,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Label(icon: Icons.category_outlined, text: genre),
                  _Label(
                    icon: isPublic
                        ? Icons.public_outlined
                        : Icons.lock_outline,
                    text: isPublic ? 'Public' : 'Private',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActiveBookCard extends StatelessWidget {
  const _ActiveBookCard({required this.book});
  final Map<String, dynamic> book;

  @override
  Widget build(BuildContext context) {
    final String title = (book['title'] as String? ?? 'Unknown book').trim();
    final String author = (book['author'] as String? ?? 'Unknown author').trim();
    final String coverUrl = (book['coverUrl'] as String? ?? '').trim();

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
            imageUrl: coverUrl.isEmpty ? null : coverUrl,
            width: 68,
            borderRadius: 8,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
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

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.username,
    required this.profileImage,
    required this.initials,
    required this.role,
  });

  final String username;
  final String profileImage;
  final String initials;
  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          UserAvatar(
            initials: initials,
            radius: 21,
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
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            role,
            style: const TextStyle(
              color: AppColors.forest,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.forest),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.forest,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _InformationCard extends StatelessWidget {
  const _InformationCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.secondary),
      ),
    );
  }
}