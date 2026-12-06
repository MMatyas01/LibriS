// lib/screens/book_request_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../utils/image_utils.dart';

class BookRequestScreen extends StatefulWidget {
  const BookRequestScreen({super.key});

  @override
  State<BookRequestScreen> createState() => _BookRequestScreenState();
}

class _BookRequestScreenState extends State<BookRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Gombok a mezők pozíciójának megtalálásához (Auto-scrollhoz)
  final _imageKey = GlobalKey();
  final _titleKey = GlobalKey<FormFieldState>();
  final _authorKey = GlobalKey<FormFieldState>();
  final _isbnKey = GlobalKey<FormFieldState>();
  final _yearKey = GlobalKey<FormFieldState>();
  final _publisherKey = GlobalKey<FormFieldState>();

  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _isbnController = TextEditingController();
  final _yearController = TextEditingController();
  final _publisherController = TextEditingController();

  String? _imageBase64;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _isbnController.dispose();
    _yearController.dispose();
    _publisherController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final encoded = await ImageUtils.pickAndEncode(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 70,
      );

      if (encoded == null) return;

      if (!ImageUtils.fitsInDocument(encoded)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image is too large. Please pick a smaller one.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() => _imageBase64 = encoded);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Segédfüggvény: odagördít egy adott widgethez
  void _scrollToWidget(GlobalKey key) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        alignment: 0.1, // Kicsit feljebb görget, hogy látszódjon a felette lévő label is
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submit() async {
    // 1. Form mezők validálása
    final isFormValid = _formKey.currentState!.validate();
    
    // 2. Kép ellenőrzése
    final isImageValid = _imageBase64 != null;

    // Ha bármi hiba van, odagördítünk a legelső hibás mezőhöz
    if (!isFormValid || !isImageValid) {
      if (!isImageValid) {
        // Kép hiányzik -> odagördítünk a képhez és toast
        _scrollToWidget(_imageKey);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please upload a cover image.'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        // TextFormField hiba van -> megkeressük a legelső hibásat
        if (!(_titleKey.currentState?.isValid ?? true)) {
          _scrollToWidget(_titleKey);
        } else if (!(_authorKey.currentState?.isValid ?? true)) {
          _scrollToWidget(_authorKey);
        } else if (!(_isbnKey.currentState?.isValid ?? true)) {
          _scrollToWidget(_isbnKey);
        } else if (!(_yearKey.currentState?.isValid ?? true)) {
          _scrollToWidget(_yearKey);
        } else if (!(_publisherKey.currentState?.isValid ?? true)) {
          _scrollToWidget(_publisherKey);
        }
      }
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must be signed in to submit a request.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await FirebaseFirestore.instance.collection('book_requests').add({
        'userId': user.uid,
        'proposedTitle': _titleController.text.trim(),
        'proposedAuthor': _authorController.text.trim(),
        'isbn': _isbnController.text.trim(),
        'publicationYear': int.parse(_yearController.text.trim()),
        'publisher': _publisherController.text.trim(),
        'imageUrl': _imageBase64,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'reviewedAt': null,
        'adminNote': '',
        'seenByUserAt': null,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Request submitted! Once approved, it will be added to the shared library for everyone to discover.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit request: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verticalGap = MediaQuery.sizeOf(context).height * 0.02;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Request a book', style: theme.textTheme.titleLarge),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            children: [
              Text(
                'Help our catalogue grow.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: verticalGap),
              Text(
                "Share the book's details. Once approved, it will be added to the shared library for everyone to discover.",
                style: theme.textTheme.bodyMedium,
              ),
              SizedBox(height: verticalGap * 1.5),

              // --- KÉPFELTÖLTÉS (Kötelező) ---
              // A Key a Containerre kerül, hogy pontosan oda tudjunk gördíteni
              Column(
                key: _imageKey, 
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(context, 'Cover image'),
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: double.infinity,
                      height: screenWidth * 0.6,
                      decoration: BoxDecoration(
                        color: AppColors.sage.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          // Ha nincs kép, egy kicsit erősebb színt kap, de nem pirosat,
                          // mert nem FormField, így nem tud alapból piros lenni.
                          color: _imageBase64 == null 
                              ? AppColors.forest.withValues(alpha: 0.6) 
                              : AppColors.forest.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: _imageBase64 != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ImageUtils.imageOrFallback(
                                base64: _imageBase64,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: screenWidth * 0.12,
                                  color: AppColors.forest,
                                ),
                                SizedBox(height: verticalGap / 2),
                                Text(
                                  'Tap to upload cover image',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.forest,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: verticalGap),

              _fieldLabel(context, 'Book title'),
              TextFormField(
                key: _titleKey, // ÚJ KEY
                controller: _titleController,
                textInputAction: TextInputAction.next,
                maxLength: 200,
                decoration: const InputDecoration(
                  hintText: 'e.g. The Atlas of Quiet Places',
                  counterText: '',
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Title is required.';
                  if (v.length > 200) return 'Title is too long (max 200).';
                  return null;
                },
              ),
              SizedBox(height: verticalGap),

              _fieldLabel(context, 'Author'),
              TextFormField(
                key: _authorKey, // ÚJ KEY
                controller: _authorController,
                textInputAction: TextInputAction.next,
                maxLength: 200,
                decoration: const InputDecoration(
                  hintText: "Enter the author's name",
                  counterText: '',
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Author is required.';
                  if (v.length > 200) return 'Author is too long (max 200).';
                  return null;
                },
              ),
              SizedBox(height: verticalGap),

              _fieldLabel(context, 'ISBN'),
              TextFormField(
                key: _isbnKey, // ÚJ KEY
                controller: _isbnController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9Xx\- ]')),
                  LengthLimitingTextInputFormatter(20),
                ],
                decoration: const InputDecoration(
                  hintText: 'Enter 10- or 13-digit ISBN',
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'ISBN is required.';
                  final digits = v.replaceAll(RegExp(r'[^0-9Xx]'), '');
                  if (digits.length != 10 && digits.length != 13) {
                    return 'ISBN must be 10 or 13 digits.';
                  }
                  return null;
                },
              ),
              SizedBox(height: verticalGap),

              _fieldLabel(context, 'Publication year'),
              TextFormField(
                key: _yearKey, // ÚJ KEY
                controller: _yearController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(
                  hintText: 'e.g. 2018',
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Publication year is required.';
                  final year = int.tryParse(v);
                  if (year == null || year < 1000 || year > 2100) {
                    return 'Enter a valid year (1000–2100).';
                  }
                  return null;
                },
              ),
              SizedBox(height: verticalGap),

              _fieldLabel(context, 'Publisher'),
              TextFormField(
                key: _publisherKey, // ÚJ KEY
                controller: _publisherController,
                textInputAction: TextInputAction.done,
                maxLength: 200,
                decoration: const InputDecoration(
                  hintText: 'Enter publisher name',
                  counterText: '',
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Publisher is required.';
                  if (v.length > 200) return 'Publisher is too long (max 200).';
                  return null;
                },
              ),
              SizedBox(height: verticalGap * 1.5),

              // --- FIGYELMEZTETŐ SZÖVEG ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.sage.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppColors.forest,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'A request, not a catalogue addition',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "After submission, your request is pending approval. "
                            "Once approved, it will be added to the shared library "
                            "so everyone can discover it.",
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: verticalGap * 1.5),

              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Submit request for review'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}