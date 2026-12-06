// lib/widgets/user_avatar.dart
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/image_utils.dart'; // ÚJ IMPORT

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.initials,
    this.radius = 20,
    this.imageUrl,
  });

  final String initials;
  final double radius;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final ImageProvider? provider = ImageUtils.providerFromBase64(imageUrl);
    final bool hasImage = provider != null;

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.sage,
      backgroundImage: provider,
      child: hasImage
          ? null
          : Text(
              initials.toUpperCase(),
              style: TextStyle(
                color: AppColors.forest,
                fontWeight: FontWeight.bold,
                fontSize: radius * 0.8,
              ),
            ),
    );
  }
}