// lib/widgets/book_cover.dart
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/image_utils.dart'; // ÚJ IMPORT

class BookCover extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double aspectRatio;
  final double borderRadius;

  const BookCover({
    super.key,
    this.imageUrl,
    this.width,
    this.aspectRatio = 2 / 3,
    this.borderRadius = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    final cover = AspectRatio(
      aspectRatio: aspectRatio,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.sage,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: AppColors.charcoal.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        // MÓDOSÍTVA: base64 kezelés
        child: ImageUtils.imageOrFallback(
          base64: imageUrl,
          fit: BoxFit.cover,
          fallback: const Icon(
            Icons.menu_book,
            color: AppColors.forest,
            size: 32,
          ),
        ),
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: cover);
    }
    return cover;
  }
}