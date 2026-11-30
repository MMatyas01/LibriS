import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Központi segédosztály a base64-es képkezeléshez.
///
/// Konvenció: a Firestore-ban a képmezők NYERS base64 stringet tárolnak
/// (NEM data URI-t). Feltöltéskor encode, megjelenítéskor decode.
class ImageUtils {
  ImageUtils._();

  // --- Decode / megjelenítés ---------------------------------------------

  /// Nyers base64 string -> ImageProvider. Ha null/üres/érvénytelen,
  /// null-t ad vissza (a hívó dönt a fallbackről).
  static ImageProvider? providerFromBase64(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final bytes = base64Decode(value);
      if (bytes.isEmpty) return null;
      return MemoryImage(Uint8List.fromList(bytes));
    } catch (_) {
      // Sérült / nem base64 tartalom – ne dobjunk, csak fallback.
      return null;
    }
  }

  /// Kényelmi widget: CircleAvatar base64 profilképpel + fallback ikonnal.
  static Widget profileAvatar({
    required String? base64,
    required double radius,
    Color? backgroundColor,
    IconData fallbackIcon = Icons.person,
    Color? fallbackIconColor,
  }) {
    final provider = providerFromBase64(base64);
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage: provider,
      child: provider == null
          ? Icon(fallbackIcon, color: fallbackIconColor, size: radius)
          : null,
    );
  }

  /// Kényelmi widget: téglalap alakú kép (borító, book request kép).
  static Widget imageOrFallback({
    required String? base64,
    required BoxFit fit,
    Widget? fallback,
  }) {
    final provider = providerFromBase64(base64);
    if (provider == null) {
      return fallback ?? const SizedBox.shrink();
    }
    return Image(image: provider, fit: fit, gaplessPlayback: true);
  }

  // --- Encode / feltöltés ------------------------------------------------

  /// XFile -> nyers base64, opcionális méretezéssel és tömörítéssel.
  /// A méretezés a Firestore 1 MB-os limitje miatt kötelező.
  static Future<String?> pickAndEncode({
    required ImageSource source,
    int maxWidth = 800,
    int imageQuality = 75,
  }) async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: source,
      maxWidth: maxWidth.toDouble(),
      imageQuality: imageQuality,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return base64Encode(bytes);
  }

  /// Már meglévő byte-okból nyers base64 (pl. ha máshonnan jön a kép).
  static String encodeBytes(Uint8List bytes) => base64Encode(bytes);

  /// Base64 string becsült byte-mérete (a Firestore limit ellenőrzéséhez).
  static int approximateBytes(String base64String) {
    final len = base64String.length;
    if (len == 0) return 0;
    final padding = base64String.endsWith('==')
        ? 2
        : base64String.endsWith('=')
            ? 1
            : 0;
    return (len * 3) ~/ 4 - padding;
  }

  /// Firestore dokumentum limit (1 MB) alatt van-e a base64 string.
  /// Egy kis biztonsági margót hagyunk (900 KB).
  static bool fitsInDocument(String base64String) {
    return approximateBytes(base64String) < 900 * 1024;
  }
}