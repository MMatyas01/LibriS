import 'package:cloud_firestore/cloud_firestore.dart';

class ReadingCircle {
  const ReadingCircle({
    required this.id,
    required this.name,
    required this.description,
    required this.genre,
    required this.ownerId,
    required this.activeBookId,
    required this.isPublic,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final String genre;
  final String ownerId;
  final String? activeBookId;
  final bool isPublic;
  final DateTime? createdAt;

  factory ReadingCircle.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data =
        document.data() ?? <String, dynamic>{};

    final String? storedBookId =
        data['activeBookId'] as String?;

    return ReadingCircle(
      id: document.id,
      name: (data['name'] as String? ?? '').trim(),
      description:
          (data['description'] as String? ?? '').trim(),
      genre: (data['genre'] as String? ?? '').trim(),
      ownerId:
          (data['ownerId'] as String? ?? '').trim(),
      activeBookId:
          storedBookId?.trim().isNotEmpty == true
              ? storedBookId!.trim()
              : null,
      isPublic: data['isPublic'] as bool? ?? false,
      createdAt: _dateTimeFromValue(
        data['createdAt'],
      ),
    );
  }

  static DateTime? _dateTimeFromValue(
    Object? value,
  ) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }

  bool isOwnedBy(String userId) {
    return ownerId == userId;
  }
}