import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/reading_circle.dart';
import '../services/reading_circle_service.dart';
import '../theme/app_colors.dart';

class EditReadingCircleScreen extends StatefulWidget {
  const EditReadingCircleScreen({super.key, required this.circle});

  final ReadingCircle circle;

  @override
  State<EditReadingCircleScreen> createState() =>
      _EditReadingCircleScreenState();
}

class _EditReadingCircleScreenState extends State<EditReadingCircleScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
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

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late String _selectedGenre;
  late bool _isPublic;
  String? _selectedBookId;

  bool _isLoadingBooks = true;
  bool _isSaving = false;
  List<_BookOption> _books = <_BookOption>[];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.circle.name);
    _descriptionController =
        TextEditingController(text: widget.circle.description);
    _selectedGenre = _genres.contains(widget.circle.genre)
        ? widget.circle.genre
        : 'Other';
    _isPublic = widget.circle.isPublic;
    _selectedBookId = widget.circle.activeBookId;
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
      _showMessage('Unable to load the book list.');
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      await _circleService.updateCircle(
        circle: widget.circle,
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
      return 'Only the circle owner can save these changes.';
    }
    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }
    if (message.startsWith('Invalid argument(s): ')) {
      return message.replaceFirst('Invalid argument(s): ', '');
    }
    return 'Unable to update the reading circle.';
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
      appBar: AppBar(title: const Text('Edit reading circle')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isPortrait =
                constraints.maxHeight >= constraints.maxWidth;
            final double contentWidth =
                constraints.maxWidth * (isPortrait ? 1 : 0.58);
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          enabled: !_isSaving,
                          maxLength: 80,
                          decoration: const InputDecoration(
                            labelText: 'Circle name',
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
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                        ),
                        SizedBox(height: verticalGap * 0.7),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedGenre,
                          isExpanded: true,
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
                              labelText: 'Currently reading',
                              prefixIcon: Icon(Icons.menu_book_outlined),
                            ),
                            items: <DropdownMenuItem<String?>>[
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('No active book'),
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
                          onPressed: _isSaving ? null : _saveChanges,
                          icon: _isSaving
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving ? 'Saving...' : 'Save changes',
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
                      ? 'Anyone can find and join this circle.'
                      : 'Only existing members can find this circle.',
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
