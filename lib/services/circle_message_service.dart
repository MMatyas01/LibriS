import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/circle_message.dart';

class CircleMessageService {
  CircleMessageService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _messages =>
      _firestore.collection('circle_messages');

  CollectionReference<Map<String, dynamic>> get _members =>
      _firestore.collection('circle_members');

  User _requireCurrentUser() {
    final User? user = _firebaseAuth.currentUser;
    if (user == null) {
      throw StateError('You must be logged in to use circle chat.');
    }
    return user;
  }

  String _membershipDocumentId({
    required String circleId,
    required String userId,
  }) {
    return '${circleId}_$userId';
  }

  Future<bool> isCurrentUserMember(String circleId) async {
    final User user = _requireCurrentUser();
    final String normalizedCircleId = circleId.trim();
    if (normalizedCircleId.isEmpty) return false;

    final String membershipId = _membershipDocumentId(
      circleId: normalizedCircleId,
      userId: user.uid,
    );
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _members.doc(membershipId).get();
    return snapshot.exists;
  }

  Future<String> sendTextMessage({
    required String circleId,
    required String content,
  }) async {
    final User user = _requireCurrentUser();
    final String normalizedCircleId = circleId.trim();
    final String normalizedContent = content.trim();

    if (normalizedCircleId.isEmpty) {
      throw ArgumentError('The circle ID cannot be empty.');
    }
    if (normalizedContent.isEmpty) {
      throw ArgumentError('The message cannot be empty.');
    }
    if (normalizedContent.length > 2000) {
      throw ArgumentError('The message cannot be longer than 2000 characters.');
    }
    if (!await isCurrentUserMember(normalizedCircleId)) {
      throw StateError(
        'You must join the reading circle before sending messages.',
      );
    }

    final DocumentReference<Map<String, dynamic>> document =
        await _messages.add(<String, dynamic>{
      'circleId': normalizedCircleId,
      'senderId': user.uid,
      'type': 'text',
      'content': normalizedContent,
      'bookId': null,
      'sentAt': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  Future<String> sendBookMessage({
    required String circleId,
    required String bookId,
    String content = '',
  }) async {
    final User user = _requireCurrentUser();
    final String normalizedCircleId = circleId.trim();
    final String normalizedBookId = bookId.trim();
    final String normalizedContent = content.trim();

    if (normalizedCircleId.isEmpty || normalizedBookId.isEmpty) {
      throw ArgumentError('The circle ID and book ID are required.');
    }
    if (normalizedContent.length > 2000) {
      throw ArgumentError('The message cannot be longer than 2000 characters.');
    }
    if (!await isCurrentUserMember(normalizedCircleId)) {
      throw StateError(
        'You must join the reading circle before sharing books.',
      );
    }

    final DocumentSnapshot<Map<String, dynamic>> bookSnapshot =
        await _firestore.collection('books').doc(normalizedBookId).get();
    if (!bookSnapshot.exists) {
      throw StateError('The selected book does not exist.');
    }

    final DocumentReference<Map<String, dynamic>> document =
        await _messages.add(<String, dynamic>{
      'circleId': normalizedCircleId,
      'senderId': user.uid,
      'type': 'book',
      'content': normalizedContent,
      'bookId': normalizedBookId,
      'sentAt': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  Stream<List<CircleMessage>> watchMessages(String circleId) {
    _requireCurrentUser();
    final String normalizedCircleId = circleId.trim();
    if (normalizedCircleId.isEmpty) {
      return Stream<List<CircleMessage>>.value(<CircleMessage>[]);
    }

    return _messages
        .where('circleId', isEqualTo: normalizedCircleId)
        .snapshots()
        .map((snapshot) {
      final List<CircleMessage> messages = snapshot.docs
          .map(CircleMessage.fromFirestore)
          .toList();
      messages.sort(_compareBySentAt);
      return messages;
    });
  }

  Future<List<CircleMessage>> getMessages(String circleId) async {
    _requireCurrentUser();
    final String normalizedCircleId = circleId.trim();
    if (normalizedCircleId.isEmpty) return <CircleMessage>[];

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _messages
        .where('circleId', isEqualTo: normalizedCircleId)
        .get();
    final List<CircleMessage> messages = snapshot.docs
        .map(CircleMessage.fromFirestore)
        .toList();
    messages.sort(_compareBySentAt);
    return messages;
  }

  int _compareBySentAt(CircleMessage first, CircleMessage second) {
    final DateTime firstDate =
        first.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final DateTime secondDate =
        second.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return firstDate.compareTo(secondDate);
  }

  Future<void> deleteMessage({required String messageId}) async {
    final User user = _requireCurrentUser();
    final String normalizedMessageId = messageId.trim();
    if (normalizedMessageId.isEmpty) {
      throw ArgumentError('The message ID cannot be empty.');
    }

    final DocumentReference<Map<String, dynamic>> reference =
        _messages.doc(normalizedMessageId);
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await reference.get();
    if (!snapshot.exists) return;

    final Map<String, dynamic> data = snapshot.data() ?? <String, dynamic>{};
    final String senderId = (data['senderId'] as String? ?? '').trim();
    final String circleId = (data['circleId'] as String? ?? '').trim();

    if (senderId == user.uid) {
      await reference.delete();
      return;
    }

    final String membershipId = _membershipDocumentId(
      circleId: circleId,
      userId: user.uid,
    );
    final DocumentSnapshot<Map<String, dynamic>> membershipSnapshot =
        await _members.doc(membershipId).get();
    final String role =
        (membershipSnapshot.data()?['role'] as String? ?? '').trim();

    if (role != 'owner' && role != 'moderator') {
      throw StateError(
        'Only the sender, owner, or moderator can delete this message.',
      );
    }
    await reference.delete();
  }
}
