import 'package:flutter/material.dart';

import '../models/reading_circle.dart';
import '../services/reading_circle_service.dart';
import '../theme/app_colors.dart';
import 'create_reading_circle_screen.dart';
import 'reading_circle_details_screen.dart';

class ReadingCirclesScreen extends StatefulWidget {
  const ReadingCirclesScreen({
    super.key,
  });

  @override
  State<ReadingCirclesScreen> createState() => _ReadingCirclesScreenState();
}

class _ReadingCirclesScreenState extends State<ReadingCirclesScreen> {
  final ReadingCircleService _circleService = ReadingCircleService();

  bool _isLoading = true;

  List<ReadingCircle> _myCircles = <ReadingCircle>[];

  List<ReadingCircle> _publicCircles = <ReadingCircle>[];

  @override
  void initState() {
    super.initState();
    _loadCircles();
  }

  Future<void> _loadCircles() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final List<dynamic> results = await Future.wait<dynamic>(
        <Future<dynamic>>[
          _circleService.getCurrentUserCircles(),
          _circleService.getPublicCircles(),
        ],
      );

      final List<ReadingCircle> myCircles = results[0] as List<ReadingCircle>;

      final List<ReadingCircle> allPublicCircles =
          results[1] as List<ReadingCircle>;

      final Set<String> myCircleIds = myCircles
          .map(
            (ReadingCircle circle) => circle.id,
          )
          .toSet();

      final List<ReadingCircle> availablePublicCircles = allPublicCircles
          .where(
            (ReadingCircle circle) => !myCircleIds.contains(
              circle.id,
            ),
          )
          .toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _myCircles = myCircles;
        _publicCircles = availablePublicCircles;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        _readableError(error),
      );
    }
  }

  Future<void> _openCreateCircle() async {
    final bool? wasCreated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const CreateReadingCircleScreen(),
      ),
    );

    if (wasCreated == true && mounted) {
      await _loadCircles();
    }
  }

  Future<void> _openCircle(
    ReadingCircle circle,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReadingCircleDetailsScreen(
          circleId: circle.id,
        ),
      ),
    );

    if (mounted) {
      await _loadCircles();
    }
  }

  Future<void> _joinCircle(
    ReadingCircle circle,
  ) async {
    try {
      await _circleService.joinPublicCircle(
        circle.id,
      );

      if (!mounted) {
        return;
      }

      _showMessage(
        'You joined ${circle.name}.',
      );

      await _loadCircles();
    } catch (error) {
      if (mounted) {
        _showMessage(
          _readableError(error),
        );
      }
    }
  }

  String _readableError(
    Object error,
  ) {
    final String message = error.toString();

    if (message.contains(
      'permission-denied',
    )) {
      return 'You do not have permission '
          'to access this reading circle.';
    }

    if (message.startsWith(
      'Bad state: ',
    )) {
      return message.replaceFirst(
        'Bad state: ',
        '',
      );
    }

    if (message.startsWith(
      'Invalid argument(s): ',
    )) {
      return message.replaceFirst(
        'Invalid argument(s): ',
        '',
      );
    }

    return 'Unable to load reading circles.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text(
          'Reading circles',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_reading_circle_fab',
        onPressed: _openCreateCircle,
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.white,
        icon: const Icon(
          Icons.group_add_outlined,
        ),
        label: const Text(
          'Create circle',
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (
            BuildContext context,
            BoxConstraints constraints,
          ) {
            final bool isWide = constraints.maxWidth > constraints.maxHeight;

            final double widthFactor = isWide ? 0.62 : 1.0;

            final double horizontalPadding = constraints.maxWidth * 0.055;

            final double verticalSpacing = constraints.maxHeight * 0.025;

            if (_isLoading) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return RefreshIndicator(
              onRefresh: _loadCircles,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  verticalSpacing,
                  horizontalPadding,
                  constraints.maxHeight * 0.12,
                ),
                child: FractionallySizedBox(
                  widthFactor: widthFactor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      SizedBox(
                        height: verticalSpacing * 0.35,
                      ),
                      Text(
                        'Join readers with similar interests, '
                        'discuss books, and share recommendations.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.secondary,
                              height: 1.4,
                            ),
                      ),
                      SizedBox(
                        height: verticalSpacing,
                      ),
                      _SectionHeader(
                        title: 'Your circles',
                        count: _myCircles.length,
                      ),
                      SizedBox(
                        height: verticalSpacing * 0.5,
                      ),
                      if (_myCircles.isEmpty)
                        const _EmptyCircleCard(
                          icon: Icons.groups_outlined,
                          title: 'No reading circles yet',
                          description: 'Join a public circle or '
                              'create your own.',
                        )
                      else
                        ..._myCircles.map(
                          (
                            ReadingCircle circle,
                          ) {
                            return _CircleCard(
                              circle: circle,
                              isMember: true,
                              onOpen: () {
                                _openCircle(circle);
                              },
                              onJoin: null,
                            );
                          },
                        ),
                      SizedBox(
                        height: verticalSpacing * 1.2,
                      ),
                      _SectionHeader(
                        title: 'Discover public circles',
                        count: _publicCircles.length,
                      ),
                      SizedBox(
                        height: verticalSpacing * 0.5,
                      ),
                      if (_publicCircles.isEmpty)
                        const _EmptyCircleCard(
                          icon: Icons.travel_explore_outlined,
                          title: 'No public circles found',
                          description: 'New public reading circles '
                              'will appear here.',
                        )
                      else
                        ..._publicCircles.map(
                          (
                            ReadingCircle circle,
                          ) {
                            return _CircleCard(
                              circle: circle,
                              isMember: false,
                              onOpen: () {
                                _openCircle(circle);
                              },
                              onJoin: () {
                                _joinCircle(circle);
                              },
                            );
                          },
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
  });

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        if (count > 0)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: AppColors.forest,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }
}

class _CircleCard extends StatelessWidget {
  const _CircleCard({
    required this.circle,
    required this.isMember,
    required this.onOpen,
    required this.onJoin,
  });

  final ReadingCircle circle;
  final bool isMember;
  final VoidCallback onOpen;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.inputBorder,
        ),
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                circle.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.charcoal,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(
                              width: 8,
                            ),
                            Icon(
                              circle.isPublic
                                  ? Icons.public_outlined
                                  : Icons.lock_outline,
                              size: 18,
                              color: AppColors.secondary,
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 5,
                        ),
                        Text(
                          circle.genre,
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
              if (circle.description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  circle.description,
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
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _CircleLabel(
                    icon: circle.isPublic
                        ? Icons.public_outlined
                        : Icons.lock_outline,
                    text: circle.isPublic ? 'Public circle' : 'Private circle',
                  ),
                  if (circle.activeBookId != null)
                    const _CircleLabel(
                      icon: Icons.menu_book_outlined,
                      text: 'Currently reading',
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isMember ? 'You are a member' : 'Open to view details',
                      style: TextStyle(
                        color:
                            isMember ? AppColors.forest : AppColors.secondary,
                        fontWeight:
                            isMember ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (onJoin != null)
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: onJoin,
                          child: const Text('Join'),
                        ),
                      ),
                    )
                  else
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.secondary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleLabel extends StatelessWidget {
  const _CircleLabel({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.ivory,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: AppColors.forest,
          ),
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
        border: Border.all(
          color: AppColors.inputBorder,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 40,
            color: AppColors.forest,
          ),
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
