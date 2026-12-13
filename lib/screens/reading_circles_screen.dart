// lib/screens/reading_circles_screen.dart
import 'package:flutter/material.dart';

import '../services/reading_circle_service.dart';
import '../theme/app_colors.dart';
import 'create_reading_circle_screen.dart';
import 'reading_circle_details_screen.dart';

class ReadingCirclesScreen extends StatefulWidget {
  const ReadingCirclesScreen({super.key});

  @override
  State<ReadingCirclesScreen> createState() => _ReadingCirclesScreenState();
}

class _ReadingCirclesScreenState extends State<ReadingCirclesScreen> {
  final ReadingCircleService _circleService = ReadingCircleService();

  bool _isLoading = true;
  List<Map<String, dynamic>> _circles = <Map<String, dynamic>>[];
  // ÚJ: A felhasználó szerepköre körönként ('owner' vagy 'member')
  Map<String, String> _myRoles = <String, String>{};

  @override
  void initState() {
    super.initState();
    _loadCircles();
  }

  Future<void> _loadCircles() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      final List<dynamic> results = await Future.wait<dynamic>([
        _circleService.getAllCircles(),
        _circleService.getCurrentUserCircles(),
      ]);

      final List<Map<String, dynamic>> allCircles =
          results[0] as List<Map<String, dynamic>>;
      final List<Map<String, dynamic>> myCircles =
          results[1] as List<Map<String, dynamic>>;

      // ÚJ: A saját körök szerepköreinek meghatározása
      final Map<String, String> myRoles = <String, String>{};

      for (final circle in myCircles) {
        final String circleId = circle['id'] as String? ?? '';
        if (circleId.isEmpty) continue;

        try {
          final membership =
              await _circleService.getCurrentUserMembership(circleId);
          if (membership != null) {
            final role = (membership['role'] as String? ?? 'member').trim();
            myRoles[circleId] = role;
          }
        } catch (_) {
          // Ha nem sikerül lekérni a tagságot, hagyjuk ki
        }
      }

      if (!mounted) return;
      setState(() {
        _circles = allCircles;
        _myRoles = myRoles;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(_readableError(error));
    }
  }

  Future<void> _openCreateCircle() async {
    final bool? wasCreated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const CreateReadingCircleScreen(),
      ),
    );
    if (wasCreated == true && mounted) await _loadCircles();
  }

  Future<void> _openCircle(Map<String, dynamic> circle) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReadingCircleDetailsScreen(
          circleId: (circle['id'] as String? ?? '').trim(),
        ),
      ),
    );
    if (mounted) await _loadCircles();
  }

  Future<void> _joinCircle(Map<String, dynamic> circle) async {
    try {
      await _circleService.joinCircle(circle['id'] as String? ?? '');
      if (!mounted) return;
      _showMessage('You joined ${circle['name']}.');
      await _loadCircles();
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    }
  }

  String _readableError(Object error) {
    final String message = error.toString();
    if (message.contains('permission-denied')) {
      return 'You do not have permission to access reading circles.';
    }
    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }
    return 'Unable to load reading circles.';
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
      appBar: AppBar(title: const Text('Reading circles')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_reading_circle_fab',
        onPressed: _openCreateCircle,
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('Create circle'),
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

            return RefreshIndicator(
              onRefresh: _loadCircles,
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: contentWidth,
                  height: constraints.maxHeight,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      verticalSpacing,
                      horizontalPadding,
                      constraints.maxHeight * 0.14,
                    ),
                    children: [
                      Text(
                        'Read together',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              color: AppColors.charcoal,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      SizedBox(height: verticalSpacing * 0.35),
                      Text(
                        'Join readers with similar interests, discuss books, and share recommendations.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.secondary,
                              height: 1.4,
                            ),
                      ),
                      SizedBox(height: verticalSpacing),
                      if (_circles.isEmpty)
                        const _EmptyCircleCard(
                          icon: Icons.groups_outlined,
                          title: 'No reading circles yet',
                          description: 'Create your own circle to get started.',
                        )
                      else
                        ..._circles.map((circle) {
                          final String circleId =
                              circle['id'] as String? ?? '';
                          final String? role = _myRoles[circleId];
                          final bool isOwner = role == 'owner';
                          final bool isMember = role != null && !isOwner;

                          return _CircleCard(
                            circle: circle,
                            isOwner: isOwner,
                            isMember: isMember,
                            onOpen: () => _openCircle(circle),
                            onJoin: () => _joinCircle(circle),
                          );
                        }),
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

class _CircleCard extends StatelessWidget {
  const _CircleCard({
    required this.circle,
    required this.isOwner,
    required this.isMember,
    required this.onOpen,
    required this.onJoin,
  });

  final Map<String, dynamic> circle;
  final bool isOwner;
  final bool isMember;
  final VoidCallback onOpen;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final String name = (circle['name'] as String? ?? 'Reading circle').trim();
    final String genre = (circle['genre'] as String? ?? '').trim();
    final String description = (circle['description'] as String? ?? '').trim();
    final bool hasActiveBook = circle['activeBookId'] != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          genre,
                          style: const TextStyle(
                            color: AppColors.forest,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 15),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (hasActiveBook)
                    const _CircleLabel(
                      icon: Icons.menu_book_outlined,
                      text: 'Currently reading',
                    ),
                  if (isOwner)
                    const _CircleLabel(
                      icon: Icons.star_outline,
                      text: 'Owner',
                    ),
                  if (isMember)
                    const _CircleLabel(
                      icon: Icons.check_circle_outline,
                      text: 'Member',
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (isOwner || isMember)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isOwner ? 'You are the owner' : 'You are a member',
                        style: TextStyle(
                          color: isOwner
                              ? AppColors.terracotta
                              : AppColors.forest,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.secondary,
                    ),
                  ],
                )
              else
                Align(
                  alignment: Alignment.centerRight,
                  child: IntrinsicWidth(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: onJoin,
                      child: const Text('Join'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleLabel extends StatelessWidget {
  const _CircleLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.ivory,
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
              color: AppColors.secondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCircleCard extends StatelessWidget {
  const _EmptyCircleCard({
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
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.forest),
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
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}