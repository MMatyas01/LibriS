import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/reading_circle_service.dart';
import '../theme/app_colors.dart';

class CreateReadingCircleScreen extends StatefulWidget {
  const CreateReadingCircleScreen({super.key});

  @override
  State<CreateReadingCircleScreen> createState() =>
      _CreateReadingCircleScreenState();
}

class _CreateReadingCircleScreenState
    extends State<CreateReadingCircleScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  final ReadingCircleService _circleService = ReadingCircleService();

  static const List<String> _genres = <String>[
    'Fantasy',
    'Romance',
    'Mystery',
    'Science Fiction',
    'Classics',
    'Non-fiction',
    'Historical Fiction',
    'Young Adult',
    'Other',
  ];

  bool _isPublic = true;
  bool _isSaving = false;
  bool _isLoadingBooks = true;
  String _selectedGenre = _genres.first;
  String? _selectedBookId;
  List<_BookOption> _books = <_BookOption>[];

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadBooks() async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance.collection('books').get();

      final List<_BookOption> books = snapshot.docs.map((document) {
        final Map<String, dynamic> data = document.data();
        return _BookOption(
          id: document.id,
          title: (data['title'] as String? ?? 'Unknown book').trim(),
          author: (data['author'] as String? ?? 'Unknown author').trim(),
        );
      }).toList()
        ..sort(
          (first, second) => first.title
              .toLowerCase()
              .compareTo(second.title.toLowerCase()),
        );

      if (!mounted) return;
      setState(() {
        _books = books;
        _isLoadingBooks = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingBooks = false);
      _showMessage('Unable to load books. You can still create the circle.');
    }
  }

  Future<void> _createCircle() async {
    final FormState? formState = _formKey.currentState;
    if (formState == null || !formState.validate() || _isSaving) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      await _circleService.createCircle(
        name: _nameController.text,
        description: _descriptionController.text,
        genre: _selectedGenre,
        isPublic: _isPublic,
        activeBookId: _selectedBookId,
      );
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
      return 'You do not have permission to create this reading circle.';
    }
    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }
    if (message.startsWith('Invalid argument(s): ')) {
      return message.replaceFirst('Invalid argument(s): ', '');
    }
    return 'Unable to create the reading circle.';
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
      appBar: AppBar(title: const Text('Create reading circle')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth > constraints.maxHeight;
            final double widthFactor = isWide ? 0.62 : 1;
            final double horizontalPadding =
                constraints.maxWidth * (isWide ? 0.025 : 0.055);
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
              child: FractionallySizedBox(
                widthFactor: widthFactor,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Bring readers together',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              color: AppColors.charcoal,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      SizedBox(height: verticalGap * 0.4),
                      Text(
                        'Create a space for a genre, a shared book, and group discussions.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.secondary,
                              height: 1.4,
                            ),
                      ),
                      SizedBox(height: verticalGap),
                      TextFormField(
                        controller: _nameController,
                        enabled: !_isSaving,
                        maxLength: 80,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Circle name',
                          hintText: 'Fantasy Readers',
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
                        validator: (value) {
                          if ((value?.trim() ?? '').length < 3) {
                            return 'Enter at least 3 characters.';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: verticalGap * 0.7),
                      TextFormField(
                        controller: _descriptionController,
                        enabled: !_isSaving,
                        maxLength: 500,
                        minLines: 3,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'What will this circle read and discuss?',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.notes_outlined),
                        ),
                      ),
                      SizedBox(height: verticalGap * 0.7),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedGenre,
                        decoration: const InputDecoration(
                          labelText: 'Genre',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: _genres
                            .map(
                              (genre) => DropdownMenuItem<String>(
                                value: genre,
                                child: Text(genre),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedGenre = value);
                                }
                              },
                      ),
                      SizedBox(height: verticalGap * 0.7),
                      if (_isLoadingBooks)
                        const Center(child: CircularProgressIndicator())
                      else
                        DropdownButtonFormField<String?>(
                          initialValue: _selectedBookId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Currently reading (optional)',
                            prefixIcon: Icon(Icons.menu_book_outlined),
                          ),
                          items: <DropdownMenuItem<String?>>[
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('No active book yet'),
                            ),
                            ..._books.map(
                              (book) => DropdownMenuItem<String?>(
                                value: book.id,
                                child: Text(
                                  '${book.title} · ${book.author}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: _isSaving
                              ? null
                              : (value) {
                                  setState(() => _selectedBookId = value);
                                },
                        ),
                      SizedBox(height: verticalGap),
                      _VisibilityCard(
                        isPublic: _isPublic,
                        enabled: !_isSaving,
                        onChanged: (value) {
                          setState(() => _isPublic = value);
                        },
                      ),
                      SizedBox(height: verticalGap * 1.2),
                      FilledButton.icon(
                        onPressed: _isSaving ? null : _createCircle,
                        icon: _isSaving
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Icon(Icons.group_add_outlined),
                        label: Text(
                          _isSaving ? 'Creating...' : 'Create circle',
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

class _VisibilityCard extends StatelessWidget {
  const _VisibilityCard({
    required this.isPublic,
    required this.enabled,
    required this.onChanged,
  });

  final bool isPublic;
  final bool enabled;
  final ValueChanged<bool> onChanged;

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
          Icon(
            isPublic ? Icons.public_outlined : Icons.lock_outline,
            color: AppColors.forest,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPublic ? 'Public circle' : 'Private circle',
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isPublic
                      ? 'Anyone can find and join. Only members can read the group chat.'
                      : 'Only existing members can find it. Owners and moderators add new members.',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isPublic,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}

class _BookOption {
  const _BookOption({
    required this.id,
    required this.title,
    required this.author,
  });

  final String id;
  final String title;
  final String author;
}
