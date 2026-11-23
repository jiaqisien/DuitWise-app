import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_guest.dart';

abstract final class GroupGuestMapper {
  static Map<String, Object?> toFirestore(GroupGuest guest) {
    return {
      'guestId': guest.guestId,
      'groupId': guest.groupId,
      'displayName': guest.displayName,
      'createdBy': guest.createdBy,
      'active': guest.active,
      'linkedUserId': guest.linkedUserId,
      'linkedAt': guest.linkedAt == null
          ? null
          : Timestamp.fromDate(guest.linkedAt!),
    };
  }

  static GroupGuest fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Group guest ${document.id} does not contain data.');
    }

    return GroupGuest(
      guestId: data['guestId'] as String? ?? document.id,
      groupId: data['groupId'] as String,
      displayName: data['displayName'] as String,
      createdBy: data['createdBy'] as String,
      active: data['active'] as bool? ?? true,
      linkedUserId: data['linkedUserId'] as String?,
      linkedAt: (data['linkedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
