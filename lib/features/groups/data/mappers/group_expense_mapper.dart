import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_expense.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';

abstract final class GroupExpenseMapper {
  static Map<String, Object?> toFirestore(GroupExpense expense) {
    return {
      'expenseId': expense.id,
      'groupId': expense.groupId,
      'payerId': expense.payerId,
      'title': expense.title,
      'participantIds': expense.participantIds,
      'splitMethod': expense.splitMethod.name,
      'subtotalMinor': expense.subtotalMinor,
      'taxMinor': expense.taxMinor,
      'serviceChargeMinor': expense.serviceChargeMinor,
      'totalMinor': expense.totalMinor,
      'currency': expense.currency,
      'paymentMethod': expense.paymentMethod.name,
      'occurredAt': Timestamp.fromDate(expense.occurredAt),
      'note': expense.note,
      'settlementStatus': expense.settlementStatus.name,
      'aiAssisted': expense.aiAssisted,
      'createdBy': expense.createdBy,
    };
  }

  static GroupExpense fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Group expense ${document.id} does not contain data.');
    }

    return GroupExpense(
      id: data['expenseId'] as String? ?? document.id,
      groupId: data['groupId'] as String,
      payerId: data['payerId'] as String,
      title: data['title'] as String,
      participantIds: List<String>.from(data['participantIds'] as List),
      splitMethod: GroupExpenseSplitMethod.values.byName(
        data['splitMethod'] as String,
      ),
      subtotalMinor: data['subtotalMinor'] as int,
      taxMinor: data['taxMinor'] as int,
      serviceChargeMinor: data['serviceChargeMinor'] as int,
      totalMinor: data['totalMinor'] as int,
      currency: data['currency'] as String,
      paymentMethod: data['paymentMethod'] == null
          ? PaymentMethod.other
          : PaymentMethod.values.byName(data['paymentMethod'] as String),
      occurredAt: (data['occurredAt'] as Timestamp).toDate(),
      note: data['note'] as String?,
      settlementStatus: GroupExpenseSettlementStatus.values.byName(
        data['settlementStatus'] as String,
      ),
      aiAssisted: data['aiAssisted'] as bool,
      createdBy: data['createdBy'] as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
