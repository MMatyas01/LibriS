import 'package:cloud_firestore/cloud_firestore.dart';

enum CircleMessageType {
  text,
  book,
}

class CircleMessage {
  const CircleMessage({
    required this.id,
    required this.circleId,
    required this.senderId,
    required this.type,
    required this.content,
    required this.bookId,
    required this.sentAt,
  });

  final String id;
  final String circleId;
  final String senderId;
  final CircleMessageType type;
  final String content;
  final String? bookId;
  final DateTime? sentAt;

  factory CircleMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data =
        document.data() ?? <String, dynamic>{};

    final String? storedBookId =
        data['bookId'] as String?;

    return CircleMessage(
      id: document.id,
      circleId:
          (data['circleId'] as String? ?? '').trim(),
      senderId:
          (data['senderId'] as String? ?? '').trim(),
      type: _typeFromString(
        data['type'] as String?,
      ),
      content:
          (data['content'] as String? ?? '').trim(),
      bookId:
          storedBookId?.trim().isNotEmpty == true
              ? storedBookId!.trim()
              : null,
      sentAt: _dateTimeFromValue(
        data['sentAt'],
      ),
    );
  }

  static CircleMessageType _typeFromString(
    String? value,
  ) {
    switch (value) {
      case 'book':
        return CircleMessageType.book;
      case 'text':
      default:
        return CircleMessageType.text;
    }
  }

  static DateTime? _dateTimeFromValue(
    Object? value,
  ) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }

  bool get isTextMessage {
    return type == CircleMessageType.text;
  }

  bool get isBookMessage {
    return type == CircleMessageType.book;
  }

  bool isSentBy(String userId) {
    return senderId == userId;
  }
}