// lib/screens/share_book_screen.dart
import 'dart:async'; // ÚJ: Timer használatához

import 'package:flutter/material.dart';

import '../services/message_service.dart';
import '../services/user_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/book_cover.dart';
import '../widgets/user_avatar.dart';

class ShareBookScreen extends StatefulWidget {
  const ShareBookScreen({
    super.key,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    this.bookCoverUrl,
  });

  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? bookCoverUrl;

  @override
  State<ShareBookScreen> createState() => _ShareBookScreenState();
}

class _ShareBookScreenState extends State<ShareBookScreen> {
  final TextEditingController _searchController = TextEditingController();
  final UserSearchService _userSearchService = UserSearchService();
  final MessageService _messageService = MessageService();

  Timer? _debounce; // ÚJ: Debounce timer

  bool _isSearching = false;
  bool _hasSearched = false;
  String? _sendingToUserId;
  String? _errorMessage;

  List<Map<String, dynamic>> _results = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    // Figyeljük a szövegváltozást a keresőmezőben
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel(); // Timer leállítása
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final String query = _searchController.text.trim();

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (query.length < 3) {
      setState(() {
        _results = <Map<String, dynamic>>[];
        _hasSearched = false;
        _errorMessage = null;
      });
      return;
    }

    // 300 ms késleltetés, hogy ne indítsunk minden leütésnél lekérdezést
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _searchUsers(query);
    });
  }

  Future<void> _searchUsers(String query) async {
    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _errorMessage = null;
    });

    try {
      final List<Map<String, dynamic>> results =
          await _userSearchService.searchByUsername(query);

      if (!mounted) return;

      setState(() {
        _results = results;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _results = <Map<String, dynamic>>[];
        _errorMessage = 'Unable to search for readers.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _shareWithUser(Map<String, dynamic> user) async {
    if (_sendingToUserId != null) return;

    final String userId = user['id'] as String;
    final String username = user['username'] as String? ?? '';

    setState(() {
      _sendingToUserId = userId;
    });

    try {
      await _messageService.sendBookMessage(
        receiverId: userId,
        bookId: widget.bookId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Book shared with $username.'),
          ),
        );

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_readableError(error)),
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _sendingToUserId = null;
        });
      }
    }
  }

  String _readableError(Object error) {
    final String message = error.toString();

    if (message.contains('permission-denied')) {
      return 'You do not have permission to share this book.';
    }

    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }

    if (message.startsWith('Invalid argument(s): ')) {
      return message.replaceFirst('Invalid argument(s): ', '');
    }

    return 'Unable to share the book.';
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

    if (parts.isNotEmpty) {
      return parts.first[0].toUpperCase();
    }

    return 'US';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Share book'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _BookPreview(
                  title: widget.bookTitle,
                  author: widget.bookAuthor,
                  coverUrl: widget.bookCoverUrl,
                ),
                const SizedBox(height: 28),
                Text(
                  'Send to a reader',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.charcoal,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  autofocus: true,
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Username',
                    hintText: 'Search by username...',
                    prefixIcon: const Icon(Icons.person_search_outlined),
                    errorText: _errorMessage,
                    suffixIcon: _isSearching
                        ? const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : const Icon(Icons.search),
                  ),
                  onSubmitted: (_) {
                    if (!_isSearching) {
                      _searchUsers(_searchController.text.trim());
                    }
                  },
                ),
                const SizedBox(height: 18),
                if (_results.isNotEmpty)
                  ..._results.map((user) {
                    final String userId = user['id'] as String;
                    final String username = user['username'] as String? ?? '';
                    final String profileImage =
                        user['profileImage'] as String? ?? '';

                    final bool isSending = _sendingToUserId == userId;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: UserAvatar(
                          initials: _initials(username),
                          radius: 22,
                          imageUrl: profileImage.isEmpty ? null : profileImage,
                        ),
                        title: Text(
                          username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: const Text('Public account'),
                        trailing: isSending
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send_outlined),
                        onTap: _sendingToUserId != null
                            ? null
                            : () {
                                _shareWithUser(user);
                              },
                      ),
                    );
                  })
                else if (_hasSearched && !_isSearching)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'No public reader found with this username.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.secondary),
                    ),
                  )
                else if (!_hasSearched)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Search by username to find a reader.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.secondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookPreview extends StatelessWidget {
  const _BookPreview({
    required this.title,
    required this.author,
    required this.coverUrl,
  });

  final String title;
  final String author;
  final String? coverUrl;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCover(
            imageUrl: coverUrl,
            width: 76,
            borderRadius: 8,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SHARING',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.charcoal,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 5),
                Text(
                  author.isEmpty ? 'Unknown author' : author,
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