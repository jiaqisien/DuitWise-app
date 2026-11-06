import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_member.dart';

abstract final class GroupMemberMapper {
  static Map<String, Object?> toFirestore(GroupMember member) {
    return {
      'groupId': member.groupId,
      'userId': member.userId,
      'displayNameSnapshot': member.displayNameSnapshot,
      'role': member.role.name,
      'status': member.status.name,
    };
  }

  static GroupMember fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Group member ${document.id} does not contain data.',
      );
    }

    return GroupMember(
      groupId: data['groupId'] as String,
      userId: data['userId'] as String? ?? document.id,
      displayNameSnapshot: data['displayNameSnapshot'] as String,
      role: GroupMemberRole.values.byName(data['role'] as String),
      status: GroupMemberStatus.values.byName(data['status'] as String),
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate(),
    );
  }
}