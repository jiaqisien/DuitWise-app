import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_expense_allocation.dart';

abstract final class GroupExpenseAllocationMapper {
  static Map<String, Object?> toFirestore(GroupExpenseAllocation allocation) {
    return {
      'expenseId': allocation.expenseId,
      'userId': allocation.userId,
      'itemSubtotalMinor': allocation.itemSubtotalMinor,
      'discountMinor': allocation.discountMinor,
      'taxMinor': allocation.taxMinor,
      'serviceChargeMinor': allocation.serviceChargeMinor,
      'shareMinor': allocation.shareMinor,
      'settledMinor': allocation.settledMinor,
      'outstandingMinor': allocation.outstandingMinor,
      'status': allocation.status.name,
    };
  }

  static GroupExpenseAllocation fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Group expense allocation ${document.id} does not contain data.',
      );
    }

    return GroupExpenseAllocation(
      expenseId: data['expenseId'] as String,
      userId: data['userId'] as String,
      itemSubtotalMinor: data['itemSubtotalMinor'] as int,
      discountMinor: data['discountMinor'] as int? ?? 0,
      taxMinor: data['taxMinor'] as int,
      serviceChargeMinor: data['serviceChargeMinor'] as int,
      shareMinor: data['shareMinor'] as int,
      settledMinor: data['settledMinor'] as int,
      outstandingMinor: data['outstandingMinor'] as int,
      status: GroupAllocationStatus.values.byName(data['status'] as String),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
