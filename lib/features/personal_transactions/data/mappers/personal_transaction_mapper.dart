import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/domain/value_objects/money.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../domain/entities/personal_transaction_enums.dart';

abstract final class PersonalTransactionMapper {
  static Map<String, Object?> toFirestore(PersonalTransaction transaction) {
    return {
      'ownerId': transaction.ownerId,
      'type': transaction.type.name,
      'amountMinor': transaction.amount.minorUnits,
      'currency': transaction.amount.currency,
      'occurredAt': Timestamp.fromDate(transaction.occurredAt),
      'categoryId': transaction.categoryId,
      'paymentMethod': transaction.paymentMethod.name,
      'note': transaction.note,
      'source': transaction.source.name,
      'groupId': transaction.groupId,
      'groupExpenseId': transaction.groupExpenseId,
      'settlementId': transaction.settlementId,
      'recurringExpenseId': transaction.recurringExpenseId,
      'syncKey': transaction.synchronisationKey,
      'status': transaction.status.name,
      'aiAssisted': transaction.aiAssisted,
    };
  }

  static PersonalTransaction fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Personal transaction ${document.id} does not contain data.',
      );
    }

    return PersonalTransaction(
      id: document.id,
      ownerId: data['ownerId'] as String,
      type: PersonalTransactionType.values.byName(data['type'] as String),
      amount: Money(
        minorUnits: data['amountMinor'] as int,
        currency: data['currency'] as String,
      ),
      occurredAt: (data['occurredAt'] as Timestamp).toDate(),
      categoryId: data['categoryId'] as String,
      paymentMethod: PaymentMethod.values.byName(
        data['paymentMethod'] as String,
      ),
      note: data['note'] as String?,
      source: PersonalTransactionSource.values.byName(data['source'] as String),
      groupId: data['groupId'] as String?,
      groupExpenseId: data['groupExpenseId'] as String?,
      settlementId: data['settlementId'] as String?,
      recurringExpenseId: data['recurringExpenseId'] as String?,
      synchronisationKey: data['syncKey'] as String?,
      status: PersonalTransactionStatus.values.byName(data['status'] as String),
      aiAssisted: data['aiAssisted'] as bool,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
