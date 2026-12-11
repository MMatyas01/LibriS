import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/circle_member.dart';
import '../models/reading_circle.dart';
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
  ReadingCircle? _circle;
  CircleMember? _membership;
  List<_MemberView> _members = <_MemberView>[];
  _BookView? _activeBook;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      final ReadingCircle? circle =
          await _circleService.getCircle(widget.circleId);
      if (circle == null) {
        throw StateError('The reading circle does not exist.');
      }

      CircleMember? membership;
      try {
        membership = await _circleService.getCurrentUserMembership(circle.id);
      } on FirebaseException {
        membership = null;
      }

      final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (membership == null &&
          currentUserId != null &&
          circle.ownerId == currentUserId) {
        membership = CircleMember(
          id: _circleService.membershipDocumentId(
            circleId: circle.id,
            userId: currentUserId,
          ),
          circleId: circle.id,
          userId: currentUserId,
          role: CircleMemberRole.owner,
          joinedAt: circle.createdAt,
        );
      }

      List<CircleMember> loadedMembers = <CircleMember>[];
      try {
        if (circle.isPublic || membership != null) {
          loadedMembers = await _circleService.getCircleMembers(circle.id);
        }
      } on FirebaseException {
        loadedMembers = <CircleMember>[];
      }

      if (membership != null &&
          !loadedMembers.any((member) => member.userId == membership!.userId)) {
        loadedMembers.add(membership);
      }

      final List<_MemberView> members = await Future.wait(
        loadedMembers.map(_buildMemberView),
      );

      _BookView? activeBook;
      if (circle.activeBookId != null) {
        final DocumentSnapshot<Map<String, dynamic>> bookSnapshot =
            await _firestore
                .collection('books')
                .doc(circle.activeBookId)
                .get();
        final Map<String, dynamic>? data = bookSnapshot.data();
        if (data != null) {
          activeBook = _BookView(
            title: (data['title'] as String? ?? 'Unknown book').trim(),
            author: (data['author'] as String? ?? 'Unknown author').trim(),
            coverUrl: (data['coverUrl'] as String? ?? '').trim(),
          );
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

  Future<_MemberView> _buildMemberView(CircleMember member) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _firestore.collection('users').doc(member.userId).get();
      final Map<String, dynamic>? data = snapshot.data();
      return _MemberView(
        member: member,
        username: (data?['username'] as String? ?? 'Reader').trim(),
        profileImage: (data?['profileImage'] as String? ?? '').trim(),
      );
    } catch (_) {
      return _MemberView(
        member: member,
        username: 'Reader',
        profileImage: '',
      );
    }
  }

  Future<void> _joinCircle() async {
    final ReadingCircle? circle = _circle;
    if (circle == null || _isChangingMembership) return;
    setState(() => _isChangingMembership = true);

    try {
      await _circleService.joinPublicCircle(circle.id);
      if (!mounted) return;
      _showMessage('You joined ${circle.name}.');
      await _loadDetails();
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    } finally {
      if (mounted) setState(() => _isChangingMembership = false);
    }
  }

  Future<void> _leaveCircle() async {
    final ReadingCircle? circle = _circle;
    if (circle == null || _isChangingMembership) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave reading circle'),
        content: Text('Leave ${circle.name}?'),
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
      await _circleService.leaveCircle(circle.id);
      if (!mounted) return;
      _showMessage('You left ${circle.name}.');
      await _loadDetails();
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    } finally {
      if (mounted) setState(() => _isChangingMembership = false);
    }
  }

  Future<void> _openEditCircle() async {
    final ReadingCircle? circle = _circle;
    if (circle == null || !(_membership?.isOwner ?? false)) return;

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
    final ReadingCircle? circle = _circle;
    if (circle == null || _membership == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CircleChatScreen(
          circleId: circle.id,
          circleName: circle.name,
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

  String _roleLabel(CircleMemberRole role) {
    switch (role) {
      case CircleMemberRole.owner:
        return 'Owner';
      case CircleMemberRole.moderator:
        return 'Moderator';
      case CircleMemberRole.member:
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
    final ReadingCircle? circle = _circle;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Reading circle'),
        actions: [
          if (_membership?.isOwner ?? false)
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
                                  circle.description.isEmpty
                                      ? 'No description provided.'
                                      : circle.description,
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
                                    onPressed: circle.isPublic &&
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
                                      circle.isPublic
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
                                  if (!_membership!.isOwner) ...[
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
                                      username: view.username,
                                      profileImage: view.profileImage,
                                      initials: _initials(view.username),
                                      role: _roleLabel(view.member.role),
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
  final ReadingCircle circle;

  @override
  Widget build(BuildContext context) {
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
                circle.name,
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
                  _Label(icon: Icons.category_outlined, text: circle.genre),
                  _Label(
                    icon: circle.isPublic
                        ? Icons.public_outlined
                        : Icons.lock_outline,
                    text: circle.isPublic ? 'Public' : 'Private',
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
  final _BookView book;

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
            imageUrl: book.coverUrl.isEmpty ? null : book.coverUrl,
            width: 68,
            borderRadius: 8,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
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
                  book.author,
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

class _MemberView {
  const _MemberView({
    required this.member,
    required this.username,
    required this.profileImage,
  });

  final CircleMember member;
  final String username;
  final String profileImage;
}

class _BookView {
  const _BookView({
    required this.title,
    required this.author,
    required this.coverUrl,
  });

  final String title;
  final String author;
  final String coverUrl;
}
