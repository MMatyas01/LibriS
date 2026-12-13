// lib/services/reading_circle_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReadingCircleService {
  ReadingCircleService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _circles {
    return _firestore.collection('reading_circles');
  }

  CollectionReference<Map<String, dynamic>> get _members {
    return _firestore.collection('circle_members');
  }

  User _requireCurrentUser() {
    final User? user = _firebaseAuth.currentUser;
    if (user == null) {
      throw StateError('You must be logged in to use reading circles.');
    }
    return user;
  }

  String membershipDocumentId({
    required String circleId,
    required String userId,
  }) {
    return '${circleId}_$userId';
  }

  Future<List<Map<String, dynamic>>> getCurrentUserCircles() async {
    final User user = _requireCurrentUser();

    final QuerySnapshot<Map<String, dynamic>> memberships = await _members
        .where('userId', isEqualTo: user.uid)
        .get();

    if (memberships.docs.isEmpty) {
      return <Map<String, dynamic>>[];
    }

    final List<String> circleIds = memberships.docs
        .map((doc) => doc.data()['circleId'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toList();

    if (circleIds.isEmpty) return <Map<String, dynamic>>[];

    final QuerySnapshot<Map<String, dynamic>> circles = await _circles
        .where(FieldPath.documentId, whereIn: circleIds)
        .get();

    return circles.docs
        .map((doc) => {'id': doc.id, ...doc.data()})
        .toList();
  }

  Future<List<Map<String, dynamic>>> getAllCircles() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _circles
    .orderBy('createdAt', descending: true)
    .get();

    return snapshot.docs
        .map((doc) => {'id': doc.id, ...doc.data()})
        .toList();
  }

  Future<Map<String, dynamic>?> getCircle(String circleId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _circles.doc(circleId).get();

    if (!snapshot.exists) return null;

    return {'id': snapshot.id, ...snapshot.data()!};
  }

  Future<List<Map<String, dynamic>>> getCircleMembers(String circleId) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _members
        .where('circleId', isEqualTo: circleId)
        .get();

    return snapshot.docs
        .map((doc) => {'id': doc.id, ...doc.data()})
        .toList();
  }

  Future<Map<String, dynamic>?> getCurrentUserMembership(
    String circleId,
  ) async {
    final User user = _requireCurrentUser();
    final String membershipId =
        membershipDocumentId(circleId: circleId, userId: user.uid);

    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _members.doc(membershipId).get();

    if (!snapshot.exists) return null;

    return {'id': snapshot.id, ...snapshot.data()!};
  }

  Future<void> createCircle({
    required String name,
    required String description,
    required String genre,
    String? activeBookId,
  }) async {
    final User user = _requireCurrentUser();
    final String normalizedName = name.trim();
    final String normalizedDescription = description.trim();
    final String normalizedGenre = genre.trim();

    if (normalizedName.length < 3) {
      throw ArgumentError('The circle name must be at least 3 characters.');
    }

    final DocumentReference<Map<String, dynamic>> circleRef =
        await _circles.add(<String, dynamic>{
      'name': normalizedName,
      'description': normalizedDescription,
      'genre': normalizedGenre,
      'ownerId': user.uid,
      'activeBookId': activeBookId?.trim().isNotEmpty == true
          ? activeBookId!.trim()
          : null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _members.doc(membershipDocumentId(circleId: circleRef.id, userId: user.uid)).set(
      <String, dynamic>{
        'circleId': circleRef.id,
        'userId': user.uid,
        'role': 'owner',
        'joinedAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> updateCircle({
    required Map<String, dynamic> circle,
    required String name,
    required String description,
    required String genre,
    String? activeBookId,
  }) async {
    final User user = _requireCurrentUser();
    final String circleId = (circle['id'] as String? ?? '').trim();

    if (circleId.isEmpty) {
      throw ArgumentError('The circle ID cannot be empty.');
    }

    if (circle['ownerId'] != user.uid) {
      throw StateError('Only the circle owner can update this circle.');
    }

    await _circles.doc(circleId).update(<String, dynamic>{
      'name': name.trim(),
      'description': description.trim(),
      'genre': genre.trim(),
      'activeBookId': activeBookId?.trim().isNotEmpty == true
          ? activeBookId!.trim()
          : null,
    });
  }

  Future<void> joinCircle(String circleId) async {
    final User user = _requireCurrentUser();

    final DocumentSnapshot<Map<String, dynamic>> circleSnapshot =
        await _circles.doc(circleId).get();
    if (!circleSnapshot.exists) {
      throw StateError('The reading circle does not exist.');
    }

    final String membershipId =
        membershipDocumentId(circleId: circleId, userId: user.uid);
    final DocumentSnapshot<Map<String, dynamic>> existingMembership =
        await _members.doc(membershipId).get();

    if (existingMembership.exists) {
      return;
    }

    await _members.doc(membershipId).set(<String, dynamic>{
      'circleId': circleId,
      'userId': user.uid,
      'role': 'member',
      'joinedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> leaveCircle(String circleId) async {
    final User user = _requireCurrentUser();
    final String membershipId =
        membershipDocumentId(circleId: circleId, userId: user.uid);

    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _members.doc(membershipId).get();

    if (!snapshot.exists) return;

    if (snapshot.data()?['role'] == 'owner') {
      throw StateError('The owner cannot leave the circle.');
    }

    await _members.doc(membershipId).delete();
  }
}