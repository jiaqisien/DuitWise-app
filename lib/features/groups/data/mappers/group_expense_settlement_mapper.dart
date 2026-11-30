import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/group_expense_settlement.dart';

abstract final class GroupExpenseSettlementMapper {
  static Map<String, Object?> toFirestore(GroupExpenseSettlement settlement) {
    return {
      'settlementId': settlement.id,
      'groupId': settlement.groupId,
      'expenseId': settlement.expenseId,
      'payerId': settlement.payerId,
      'participantId': settlement.participantId,
      'amountMinor': settlement.amountMinor,
      'currency': settlement.currency,
      'paymentMethod': settlement.paymentMethod.name,
      'paidAt': Timestamp.fromDate(settlement.paidAt),
      'recordedBy': settlement.recordedBy,
      'note': settlement.note,
    };
  }

  static GroupExpenseSettlement fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Group settlement ${document.id} does not contain data.',
      );
    }

    return GroupExpenseSettlement(
      id: data['settlementId'] as String,
      groupId: data['groupId'] as String,
      expenseId: data['expenseId'] as String,
      payerId: data['payerId'] as String,
      participantId: data['participantId'] as String,
      amountMinor: data['amountMinor'] as int,
      currency: data['currency'] as String,
      paymentMethod: PaymentMethod.values.byName(
        data['paymentMethod'] as String,
      ),
      paidAt: (data['paidAt'] as Timestamp).toDate(),
      recordedBy: data['recordedBy'] as String,
      note: data['note'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
