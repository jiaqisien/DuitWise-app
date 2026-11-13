import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_enums.dart';

abstract final class ExpenseGroupMapper {
  static Map<String, Object?> toFirestore(ExpenseGroup group) {
    return {
      'groupId': group.id,
      'ownerId': group.ownerId,
      'name': group.name,
      'defaultCurrency': group.defaultCurrency,
      'status': group.status.name,
      'memberCount': group.memberCount,
      'maximumMembers': group.maximumMembers,
    };
  }

  static ExpenseGroup fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Group ${document.id} does not contain data.');
    }

    return ExpenseGroup(
      id: data['groupId'] as String? ?? document.id,
      ownerId: data['ownerId'] as String,
      name: data['name'] as String,
      defaultCurrency: data['defaultCurrency'] as String,
      status: GroupStatus.values.byName(data['status'] as String),
      memberCount: data['memberCount'] as int? ?? 1,
      maximumMembers: data['maximumMembers'] as int? ?? 25,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
