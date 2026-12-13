// lib/services/circle_message_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CircleMessageService {
  CircleMessageService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _messages {
    return _firestore.collection('circle_messages');
  }

  User _requireCurrentUser() {
    final User? user = _firebaseAuth.currentUser;
    if (user == null) {
      throw StateError('You must be logged in to use the group chat.');
    }
    return user;
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String circleId) {
    return _messages
        .where('circleId', isEqualTo: circleId)
        .snapshots()
        .map((snapshot) {
      final List<Map<String, dynamic>> messages = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      messages.sort((a, b) {
        final aTime = (a['sentAt'] as Timestamp?)?.toDate() ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = (b['sentAt'] as Timestamp?)?.toDate() ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return aTime.compareTo(bTime);
      });

      return messages;
    });
  }

  Future<void> sendTextMessage({
    required String circleId,
    required String content,
  }) async {
    final User user = _requireCurrentUser();
    final String normalizedContent = content.trim();

    if (normalizedContent.isEmpty) {
      throw ArgumentError('The message cannot be empty.');
    }

    if (normalizedContent.length > 2000) {
      throw ArgumentError('The message cannot be longer than 2000 characters.');
    }

    await _messages.add(<String, dynamic>{
      'circleId': circleId,
      'senderId': user.uid,
      'content': normalizedContent,
      'sentAt': FieldValue.serverTimestamp(),
    });
  }
}