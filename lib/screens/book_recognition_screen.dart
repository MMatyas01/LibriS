// lib/screens/book_recognition_screen.dart
import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import 'book_details_screen.dart';

// Keresési módok
enum ScanMode { cover, titlePage, isbn }

class BookRecognitionScreen extends StatefulWidget {
  final Function(int)? onNavigateToTab;

  const BookRecognitionScreen({super.key, this.onNavigateToTab});

  @override
  State<BookRecognitionScreen> createState() => _BookRecognitionScreenState();
}

class _BookRecognitionScreenState extends State<BookRecognitionScreen>
    with WidgetsBindingObserver {
  // Kamera változók
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;

  // OCR
  late final TextRecognizer _textRecognizer;

  // UI állapotok
  ScanMode _currentMode = ScanMode.cover;
  bool _isProcessing = false;
  String _statusText = 'No book identified yet';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _statusText = 'No cameras found on this device';
        });
        return;
      }

      final camera = _cameras[_selectedCameraIndex];
      _controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusText = 'Error initializing camera: $e';
        });
      }
    }
  }

  void _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    setState(() {
      _isFlashOn = !_isFlashOn;
    });

    await _controller!.setFlashMode(
      _isFlashOn ? FlashMode.torch : FlashMode.off,
    );
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;

    setState(() {
      _isCameraInitialized = false;
      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    });

    await _controller?.dispose();
    await _initializeCamera();
  }

  // ---------- FŐ LOGIKA: KÉP RÖGZÍTÉSE ÉS FELISMERÉSE ----------

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[áàâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[íìîï]'), 'i')
        .replaceAll(RegExp(r'[óòôöő]'), 'o')
        .replaceAll(RegExp(r'[úùûüű]'), 'u')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> _getWords(String text) {
    return _normalizeText(text).split(' ').where((w) => w.length >= 3).toList();
  }

  int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    List<int> v0 = List<int>.filled(t.length + 1, 0);
    List<int> v1 = List<int>.filled(t.length + 1, 0);

    for (int i = 0; i < v0.length; i++) {
      v0[i] = i;
    }

    for (int i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < t.length; j++) {
        int cost = (s[i] == t[j]) ? 0 : 1;
        v1[j + 1] = _min3(v1[j] + 1, v0[j + 1] + 1, v0[j] + cost);
      }
      for (int j = 0; j < v0.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v1[t.length];
  }

  int _min3(int a, int b, int c) {
    return (a < b) ? ((a < c) ? a : c) : ((b < c) ? b : c);
  }

  bool _isSimilar(String a, String b) {
    if (a == b) return true;
    if (a.contains(b) || b.contains(a)) return true;
    final dist = _levenshtein(a, b);
    return dist <= 2;
  }

  Future<void> _captureAndRecognize() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    try {
      final XFile image = await _controller!.takePicture();
      await _processImage(File(image.path));
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _statusText = 'Error capturing image: $e';
      });
    }
  }

  Future<void> _pickImageFromGallery() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        await _processImage(File(image.path));
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _statusText = 'Error picking image: $e';
      });
    }
  }

  Future<void> _processImage(File imageFile) async {
    setState(() {
      _isProcessing = true;
      _statusText = 'Analyzing...';
    });

    try {
      final InputImage inputImage = InputImage.fromFilePath(imageFile.path);
      final RecognizedText recognizedText =
          await _textRecognizer.processImage(inputImage);

      final String extractedText = recognizedText.text.trim();

      if (extractedText.isEmpty) {
        setState(() {
          _isProcessing = false;
          _statusText = 'No text found on image';
        });
        return;
      }

      Map<String, dynamic>? foundBook;

      // Módtól függő keresés
      if (_currentMode == ScanMode.isbn) {
        foundBook = await _searchByIsbn(extractedText);
      } else if (_currentMode == ScanMode.titlePage) {
        foundBook = await _searchByText(extractedText);
      } else {
        // Cover mód: először ISBN-t próbál, ha nem megy, akkor szöveget
        foundBook = await _searchByIsbn(extractedText) ??
            await _searchByText(extractedText);
      }

      if (foundBook == null) {
        setState(() {
          _isProcessing = false;
          _statusText = 'No matching book found';
        });
        _showNotFoundDialog();
        return;
      }

      final String? status = await _getLibraryStatus(foundBook['id']);

      setState(() {
        _isProcessing = false;
        _statusText = 'Book found!';
      });

      _showBookFoundDialog(foundBook, status);
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _statusText = 'Error processing image: $e';
      });
    }
  }

  /// Robusztus ISBN kinyerő
  String? _extractIsbn(String text) {
    final candidates = RegExp(r'[\dXx][\dXx\-\s]{8,16}[\dXx]')
        .allMatches(text)
        .map((m) => m.group(0)!)
        .toList();

    for (final candidate in candidates) {
      final digits =
          candidate.replaceAll(RegExp(r'[^0-9Xx]'), '').toUpperCase();

      if (digits.length == 13 && RegExp(r'^97[89]\d{10}$').hasMatch(digits)) {
        return digits;
      }
      if (digits.length == 10 && RegExp(r'^\d{9}[\dX]$').hasMatch(digits)) {
        return digits;
      }
    }

    return null;
  }

  /// Keresés ISBN alapján (hibrid: szerver, majd cache fallback)
  Future<Map<String, dynamic>?> _searchByIsbn(String text) async {
    final booksRef = FirebaseFirestore.instance.collection('books');
    final isbn = _extractIsbn(text);

    if (isbn == null) return null;

    // 1. Pontos egyezés (szerverről, fallback cache-re)
    try {
      var snapshot = await booksRef
          .where('isbn', isEqualTo: isbn)
          .limit(1)
          .get(const GetOptions(source: Source.server));
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        data['id'] = snapshot.docs.first.id;
        return data;
      }
    } catch (e) {
      // Ha nincs net, próbáljuk cache-ből
      var snapshot = await booksRef
          .where('isbn', isEqualTo: isbn)
          .limit(1)
          .get(const GetOptions(source: Source.cache));
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        data['id'] = snapshot.docs.first.id;
        return data;
      }
    }

    // 2. Kötőjelezett formátum
    if (isbn.length == 13) {
      final formatted = '${isbn.substring(0, 3)}-${isbn.substring(3, 4)}-'
          '${isbn.substring(4, 7)}-${isbn.substring(7, 12)}-${isbn.substring(12)}';

      try {
        var snapshot = await booksRef
            .where('isbn', isEqualTo: formatted)
            .limit(1)
            .get(const GetOptions(source: Source.server));
        if (snapshot.docs.isNotEmpty) {
          final data = snapshot.docs.first.data();
          data['id'] = snapshot.docs.first.id;
          return data;
        }
      } catch (e) {
        var snapshot = await booksRef
            .where('isbn', isEqualTo: formatted)
            .limit(1)
            .get(const GetOptions(source: Source.cache));
        if (snapshot.docs.isNotEmpty) {
          final data = snapshot.docs.first.data();
          data['id'] = snapshot.docs.first.id;
          return data;
        }
      }
    }

    // 3. Tisztított összehasonlítás (fallback)
    QuerySnapshot<Map<String, dynamic>> allBooks;
    try {
      allBooks = await booksRef.get(const GetOptions(source: Source.server));
    } catch (e) {
      allBooks = await booksRef.get(const GetOptions(source: Source.cache));
    }

    for (final doc in allBooks.docs) {
      final storedIsbn = (doc.data()['isbn'] ?? '').toString();
      final cleanStoredIsbn =
          storedIsbn.replaceAll(RegExp(r'[^0-9Xx]'), '').toUpperCase();

      if (cleanStoredIsbn == isbn) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }
    }

    return null;
  }

  /// Keresés szöveg (cím/szerző) alapján (hibrid: szerver, majd cache fallback)
  Future<Map<String, dynamic>?> _searchByText(String text) async {
    final booksRef = FirebaseFirestore.instance.collection('books');
    final ocrWords = _getWords(text);
    if (ocrWords.isEmpty) return null;

    QuerySnapshot<Map<String, dynamic>> allBooksSnapshot;
    try {
      allBooksSnapshot =
          await booksRef.get(const GetOptions(source: Source.server));
    } catch (e) {
      allBooksSnapshot =
          await booksRef.get(const GetOptions(source: Source.cache));
    }

    for (final doc in allBooksSnapshot.docs) {
      final data = doc.data();
      final titleWords = _getWords((data['title'] ?? '').toString());
      final authorWords = _getWords((data['author'] ?? '').toString());

      if (titleWords.isNotEmpty) {
        int matchedTitleWords = 0;
        for (final tWord in titleWords) {
          if (ocrWords.any((oWord) => _isSimilar(oWord, tWord))) {
            matchedTitleWords++;
          }
        }
        final ratio = matchedTitleWords / titleWords.length;

        if (ratio >= 0.7) {
          data['id'] = doc.id;
          return data;
        }
      }

      if (authorWords.isNotEmpty) {
        int matchedAuthorWords = 0;
        for (final aWord in authorWords) {
          if (ocrWords.any((oWord) => _isSimilar(oWord, aWord))) {
            matchedAuthorWords++;
          }
        }
        final ratio = matchedAuthorWords / authorWords.length;

        if (ratio >= 0.7) {
          data['id'] = doc.id;
          return data;
        }
      }
    }

    return null;
  }

  Future<String?> _getLibraryStatus(String bookId) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return null;

    final snapshot = await FirebaseFirestore.instance
        .collection('library_entries')
        .where('userId', isEqualTo: userId)
        .where('bookId', isEqualTo: bookId)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.first.data()['status'] as String?;
    }
    return null;
  }

  // ---------- DIALÓGUSOK ----------

  void _showBookFoundDialog(Map<String, dynamic> book, String? status) {
    String statusText;
    if (status == null) {
      statusText = 'Not in your library';
    } else if (status == 'reading') {
      statusText = 'In your library · Reading';
    } else if (status == 'finished') {
      statusText = 'In your library · Finished';
    } else {
      statusText = 'In your library · Want to read';
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Book found!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              book['title'] ?? 'Unknown Title',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(book['author'] ?? 'Unknown Author'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.sage,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusText,
                style: const TextStyle(
                  color: AppColors.forest,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.forest,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BookDetailsScreen(
                    bookId: book['id'],
                    bookData: book,
                    currentStatus: status,
                    onNavigateToTab: widget.onNavigateToTab ?? (index) {},
                  ),
                ),
              );
            },
            child: const Text('View Details'),
          ),
        ],
      ),
    );
  }

  void _showNotFoundDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Book not found'),
        content: const Text(
          'We couldn\'t find a matching book. Would you like to try again with a different mode?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _statusText = 'No book identified yet';
              });
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    const Color onCameraTextColor = Colors.white;

    // A kamera előnézet szövege a választott módtól függ
    String frameGuideText;
    switch (_currentMode) {
      case ScanMode.cover:
        frameGuideText = 'KEEP THE WHOLE COVER IN FRAME';
        break;
      case ScanMode.titlePage:
        frameGuideText = 'KEEP THE TITLE PAGE IN FRAME';
        break;
      case ScanMode.isbn:
        frameGuideText = 'KEEP THE ISBN IN FRAME';
        break;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: _isCameraInitialized && _controller != null
                ? SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _controller!.value.previewSize?.height ??
                            screenSize.width,
                        height: _controller!.value.previewSize?.width ??
                            screenSize.height,
                        child: CameraPreview(_controller!),
                      ),
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.4),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: constraints.maxWidth * 0.04,
                        vertical: constraints.maxHeight * 0.02,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back,
                                color: onCameraTextColor),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Recognize a book',
                                  style: TextStyle(
                                    color: onCameraTextColor,
                                    fontSize: screenSize.width * 0.05,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _isFlashOn ? Icons.flash_on : Icons.flash_off,
                              color: _isFlashOn
                                  ? Colors.yellow
                                  : onCameraTextColor,
                            ),
                            onPressed: _toggleFlash,
                          ),
                        ],
                      ),
                    ),

                    // Módválasztó sáv
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: constraints.maxWidth * 0.04,
                        vertical: constraints.maxHeight * 0.01,
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildModeChip('Cover', ScanMode.cover),
                            SizedBox(width: screenSize.width * 0.02),
                            _buildModeChip('Title Page', ScanMode.titlePage),
                            SizedBox(width: screenSize.width * 0.02),
                            _buildModeChip('ISBN', ScanMode.isbn),
                          ],
                        ),
                      ),
                    ),

                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: constraints.maxWidth * 0.1,
                              vertical: constraints.maxHeight * 0.05,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: screenSize.width * 0.005,
                              ),
                              borderRadius: BorderRadius.circular(
                                  screenSize.width * 0.04),
                            ),
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: constraints.maxWidth * 0.04,
                        vertical: constraints.maxHeight * 0.02,
                      ),
                      child: Column(
                        children: [
                          // Dinamikus "KEEP ... IN FRAME" panel
                          Container(
                            padding: EdgeInsets.symmetric(
                              vertical: screenSize.height * 0.01,
                              horizontal: screenSize.width * 0.04,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(
                                  screenSize.width * 0.05),
                            ),
                            child: Text(
                              frameGuideText,
                              style: TextStyle(
                                color: onCameraTextColor,
                                fontSize: screenSize.width * 0.03,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),

                          SizedBox(height: constraints.maxHeight * 0.03),

                          // Státusz szöveg
                          Text(
                            _statusText,
                            style: TextStyle(
                              color: onCameraTextColor.withValues(alpha: 0.9),
                              fontSize: screenSize.width * 0.035,
                            ),
                          ),

                          SizedBox(height: constraints.maxHeight * 0.02),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildActionButton(
                                icon: Icons.photo_library,
                                onTap: _isProcessing
                                    ? () {}
                                    : _pickImageFromGallery,
                                size: screenSize.width * 0.12,
                              ),
                              GestureDetector(
                                onTap: _isProcessing || !_isCameraInitialized
                                    ? null
                                    : _captureAndRecognize,
                                child: Container(
                                  width: screenSize.width * 0.2,
                                  height: screenSize.width * 0.2,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: screenSize.width * 0.015,
                                    ),
                                  ),
                                  child: Center(
                                    child: _isProcessing
                                        ? SizedBox(
                                            width: screenSize.width * 0.08,
                                            height: screenSize.width * 0.08,
                                            child:
                                                const CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 3,
                                            ),
                                          )
                                        : Container(
                                            width: screenSize.width * 0.15,
                                            height: screenSize.width * 0.15,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Theme.of(context)
                                                  .primaryColor,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              _buildActionButton(
                                icon: Icons.flip_camera_ios,
                                onTap: _switchCamera,
                                size: screenSize.width * 0.12,
                              ),
                            ],
                          ),

                          SizedBox(height: constraints.maxHeight * 0.02),

                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Text(
                              'Search manually instead',
                              style: TextStyle(
                                color: onCameraTextColor.withValues(alpha: 0.9),
                                fontSize: screenSize.width * 0.035,
                                decoration: TextDecoration.underline,
                                decorationColor:
                                    onCameraTextColor.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeChip(String label, ScanMode mode) {
    final isSelected = _currentMode == mode;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _currentMode = mode;
            _statusText = 'No book identified yet';
          });
        }
      },
      selectedColor: AppColors.forest,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.white70,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      backgroundColor: Colors.black.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.forest : Colors.white30,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required double size,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: size * 0.6,
        ),
      ),
    );
  }
}