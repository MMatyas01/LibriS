import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/circle_member.dart';
import '../models/reading_circle.dart';

class ReadingCircleService {
  ReadingCircleService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _circles {
    return _firestore.collection(
      'reading_circles',
    );
  }

  CollectionReference<Map<String, dynamic>> get _members {
    return _firestore.collection(
      'circle_members',
    );
  }

  User _requireCurrentUser() {
    final User? user = _firebaseAuth.currentUser;

    if (user == null) {
      throw StateError(
        'You must be logged in to use reading circles.',
      );
    }

    return user;
  }

  String membershipDocumentId({
    required String circleId,
    required String userId,
  }) {
    return '${circleId}_$userId';
  }

  Future<String> createCircle({
    required String name,
    required String description,
    required String genre,
    required bool isPublic,
    String? activeBookId,
  }) async {
    final User user = _requireCurrentUser();

    final String normalizedName = name.trim();

    final String normalizedDescription = description.trim();

    final String normalizedGenre = genre.trim();

    final String? normalizedBookId =
        activeBookId?.trim().isNotEmpty == true ? activeBookId!.trim() : null;

    _validateCircle(
      name: normalizedName,
      description: normalizedDescription,
      genre: normalizedGenre,
    );

    if (normalizedBookId != null) {
      final DocumentSnapshot<Map<String, dynamic>> bookSnapshot =
          await _firestore.collection('books').doc(normalizedBookId).get();

      if (!bookSnapshot.exists) {
        throw StateError(
          'The selected book does not exist.',
        );
      }
    }

    final DocumentReference<Map<String, dynamic>> circleReference =
        _circles.doc();

    try {
      await circleReference.set(
        <String, dynamic>{
          'name': normalizedName,
          'description': normalizedDescription,
          'genre': normalizedGenre,
          'ownerId': user.uid,
          'activeBookId': normalizedBookId,
          'isPublic': isPublic,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );

      final String membershipId = membershipDocumentId(
        circleId: circleReference.id,
        userId: user.uid,
      );

      await _members.doc(membershipId).set(
        <String, dynamic>{
          'circleId': circleReference.id,
          'userId': user.uid,
          'role': 'owner',
          'joinedAt': FieldValue.serverTimestamp(),
        },
      );

      return circleReference.id;
    } catch (_) {
      /*
       * Prevent an incomplete circle if creating
       * the owner membership fails.
       */
      try {
        await circleReference.delete();
      } catch (_) {
        // Preserve the original exception.
      }

      rethrow;
    }
  }

  Future<void> updateCircle({
    required ReadingCircle circle,
    required String name,
    required String description,
    required String genre,
    required bool isPublic,
    String? activeBookId,
  }) async {
    final User user = _requireCurrentUser();

    if (!circle.isOwnedBy(user.uid)) {
      throw StateError('Only the circle owner can edit this reading circle.');
    }

    final String normalizedName = name.trim();
    final String normalizedDescription = description.trim();
    final String normalizedGenre = genre.trim();
    final String? normalizedBookId =
        activeBookId?.trim().isNotEmpty == true ? activeBookId!.trim() : null;

    _validateCircle(
      name: normalizedName,
      description: normalizedDescription,
      genre: normalizedGenre,
    );

    if (normalizedBookId != null) {
      final DocumentSnapshot<Map<String, dynamic>> bookSnapshot =
          await _firestore.collection('books').doc(normalizedBookId).get();
      if (!bookSnapshot.exists) {
        throw StateError('The selected book does not exist.');
      }
    }

    await _circles.doc(circle.id).update(<String, dynamic>{
      'name': normalizedName,
      'description': normalizedDescription,
      'genre': normalizedGenre,
      'activeBookId': normalizedBookId,
      'isPublic': isPublic,
    });
  }

  Future<List<ReadingCircle>> getPublicCircles() async {
    _requireCurrentUser();

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _circles
        .where(
          'isPublic',
          isEqualTo: true,
        )
        .get();

    final List<ReadingCircle> circles = snapshot.docs
        .map(
          ReadingCircle.fromFirestore,
        )
        .toList();

    circles.sort(_compareByCreatedAt);

    return circles;
  }

  Stream<List<ReadingCircle>> watchPublicCircles() {
    _requireCurrentUser();

    return _circles
        .where(
          'isPublic',
          isEqualTo: true,
        )
        .snapshots()
        .map(
      (
        QuerySnapshot<Map<String, dynamic>> snapshot,
      ) {
        final List<ReadingCircle> circles = snapshot.docs
            .map(
              ReadingCircle.fromFirestore,
            )
            .toList();

        circles.sort(_compareByCreatedAt);

        return circles;
      },
    );
  }

  Future<ReadingCircle?> getCircle(
    String circleId,
  ) async {
    _requireCurrentUser();

    final String normalizedCircleId = circleId.trim();

    if (normalizedCircleId.isEmpty) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _circles.doc(normalizedCircleId).get();

    if (!snapshot.exists) {
      return null;
    }

    return ReadingCircle.fromFirestore(
      snapshot,
    );
  }

  Future<List<CircleMember>> getCurrentUserMemberships() async {
    final User user = _requireCurrentUser();

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _members
        .where(
          'userId',
          isEqualTo: user.uid,
        )
        .get();

    final List<CircleMember> memberships = snapshot.docs
        .map(
          CircleMember.fromFirestore,
        )
        .toList();

    memberships.sort(
      (
        CircleMember first,
        CircleMember second,
      ) {
        final DateTime firstDate = first.joinedAt ??
            DateTime.fromMillisecondsSinceEpoch(
              0,
            );

        final DateTime secondDate = second.joinedAt ??
            DateTime.fromMillisecondsSinceEpoch(
              0,
            );

        return secondDate.compareTo(
          firstDate,
        );
      },
    );

    return memberships;
  }

  Future<List<ReadingCircle>> getCurrentUserCircles() async {
    final List<CircleMember> memberships = await getCurrentUserMemberships();

    if (memberships.isEmpty) {
      return <ReadingCircle>[];
    }

    final List<ReadingCircle?> results = await Future.wait(
      memberships.map(
        (CircleMember membership) {
          return getCircle(
            membership.circleId,
          );
        },
      ),
    );

    return results.whereType<ReadingCircle>().toList()
      ..sort(_compareByCreatedAt);
  }

  Future<CircleMember?> getCurrentUserMembership(
    String circleId,
  ) async {
    final User user = _requireCurrentUser();

    final String normalizedCircleId = circleId.trim();

    if (normalizedCircleId.isEmpty) {
      return null;
    }

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _members
        .where(
          'circleId',
          isEqualTo: normalizedCircleId,
        )
        .where(
          'userId',
          isEqualTo: user.uid,
        )
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    return CircleMember.fromFirestore(
      snapshot.docs.first,
    );
  }

  Future<bool> isCurrentUserMember(
    String circleId,
  ) async {
    final CircleMember? membership = await getCurrentUserMembership(
      circleId,
    );

    return membership != null;
  }

  Future<void> joinPublicCircle(
    String circleId,
  ) async {
    final User user = _requireCurrentUser();

    final String normalizedCircleId = circleId.trim();

    if (normalizedCircleId.isEmpty) {
      throw ArgumentError(
        'The circle ID cannot be empty.',
      );
    }

    final ReadingCircle? circle = await getCircle(
      normalizedCircleId,
    );

    if (circle == null) {
      throw StateError(
        'The reading circle does not exist.',
      );
    }

    if (!circle.isPublic) {
      throw StateError(
        'Private reading circles require an invitation.',
      );
    }

    if (circle.ownerId == user.uid) {
      return;
    }

    final String membershipId = membershipDocumentId(
      circleId: normalizedCircleId,
      userId: user.uid,
    );

    final DocumentReference<Map<String, dynamic>> reference =
        _members.doc(membershipId);

    await reference.set(
      <String, dynamic>{
        'circleId': normalizedCircleId,
        'userId': user.uid,
        'role': 'member',
        'joinedAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> leaveCircle(
    String circleId,
  ) async {
    final User user = _requireCurrentUser();

    final String normalizedCircleId = circleId.trim();

    final String membershipId = membershipDocumentId(
      circleId: normalizedCircleId,
      userId: user.uid,
    );

    final DocumentReference<Map<String, dynamic>> reference =
        _members.doc(membershipId);

    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await reference.get();

    if (!snapshot.exists) {
      return;
    }

    final CircleMember membership = CircleMember.fromFirestore(
      snapshot,
    );

    if (membership.isOwner) {
      throw StateError(
        'The circle owner cannot leave the circle.',
      );
    }

    await reference.delete();
  }

  Future<List<CircleMember>> getCircleMembers(
    String circleId,
  ) async {
    _requireCurrentUser();

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _members
        .where(
          'circleId',
          isEqualTo: circleId.trim(),
        )
        .get();

    final List<CircleMember> members = snapshot.docs
        .map(
          CircleMember.fromFirestore,
        )
        .toList();

    members.sort(
      (
        CircleMember first,
        CircleMember second,
      ) {
        final int firstPriority = _rolePriority(first.role);

        final int secondPriority = _rolePriority(second.role);

        if (firstPriority != secondPriority) {
          return firstPriority.compareTo(
            secondPriority,
          );
        }

        return first.userId.compareTo(
          second.userId,
        );
      },
    );

    return members;
  }

  Future<int> getMemberCount(
    String circleId,
  ) async {
    final List<CircleMember> members = await getCircleMembers(
      circleId,
    );

    return members.length;
  }

  void _validateCircle({
    required String name,
    required String description,
    required String genre,
  }) {
    if (name.length < 3) {
      throw ArgumentError(
        'The circle name must be at least 3 characters long.',
      );
    }

    if (name.length > 80) {
      throw ArgumentError(
        'The circle name cannot be longer than 80 characters.',
      );
    }

    if (description.length > 500) {
      throw ArgumentError(
        'The description cannot be longer than 500 characters.',
      );
    }

    if (genre.isEmpty) {
      throw ArgumentError(
        'Select a genre for the reading circle.',
      );
    }

    if (genre.length > 80) {
      throw ArgumentError(
        'The genre cannot be longer than 80 characters.',
      );
    }
  }

  int _compareByCreatedAt(
    ReadingCircle first,
    ReadingCircle second,
  ) {
    final DateTime firstDate = first.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(
          0,
        );

    final DateTime secondDate = second.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(
          0,
        );

    return secondDate.compareTo(firstDate);
  }

  int _rolePriority(
    CircleMemberRole role,
  ) {
    switch (role) {
      case CircleMemberRole.owner:
        return 0;
      case CircleMemberRole.moderator:
        return 1;
      case CircleMemberRole.member:
        return 2;
    }
  }
}
