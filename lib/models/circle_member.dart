import 'package:cloud_firestore/cloud_firestore.dart';

enum CircleMemberRole {
  owner,
  moderator,
  member,
}

class CircleMember {
  const CircleMember({
    required this.id,
    required this.circleId,
    required this.userId,
    required this.role,
    required this.joinedAt,
  });

  final String id;
  final String circleId;
  final String userId;
  final CircleMemberRole role;
  final DateTime? joinedAt;

  factory CircleMember.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data =
        document.data() ?? <String, dynamic>{};

    return CircleMember(
      id: document.id,
      circleId:
          (data['circleId'] as String? ?? '').trim(),
      userId:
          (data['userId'] as String? ?? '').trim(),
      role: _roleFromString(
        data['role'] as String?,
      ),
      joinedAt: _dateTimeFromValue(
        data['joinedAt'],
      ),
    );
  }

  static CircleMemberRole _roleFromString(
    String? value,
  ) {
    switch (value) {
      case 'owner':
        return CircleMemberRole.owner;
      case 'moderator':
        return CircleMemberRole.moderator;
      default:
        return CircleMemberRole.member;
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

  bool get isOwner {
    return role == CircleMemberRole.owner;
  }

  bool get isModerator {
    return role == CircleMemberRole.moderator;
  }

  bool get canManageMembers {
    return isOwner || isModerator;
  }
}