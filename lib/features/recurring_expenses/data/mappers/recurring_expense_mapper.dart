import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/domain/value_objects/money.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/recurring_expense.dart';
import '../../domain/entities/recurring_expense_enums.dart';

abstract final class RecurringExpenseMapper {
  static Map<String, Object?> toFirestore(RecurringExpense recurringExpense) {
    return {
      'ownerId': recurringExpense.ownerId,
      'title': recurringExpense.title,
      'amountMinor': recurringExpense.amount.minorUnits,
      'currency': recurringExpense.amount.currency,
      'categoryId': recurringExpense.categoryId,
      'paymentMethod': recurringExpense.paymentMethod.name,
      'frequency': recurringExpense.frequency.name,
      'interval': recurringExpense.interval,
      'nextDueAt': Timestamp.fromDate(recurringExpense.nextDueAt),
      'endAt': recurringExpense.endAt == null
          ? null
          : Timestamp.fromDate(recurringExpense.endAt!),
      'reminderDaysBefore': recurringExpense.reminderDaysBefore,
      'active': recurringExpense.active,
    };
  }

  static RecurringExpense fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Recurring expense ${document.id} does not contain data.',
      );
    }

    return RecurringExpense(
      id: document.id,
      ownerId: data['ownerId'] as String,
      title: data['title'] as String,
      amount: Money(
        minorUnits: data['amountMinor'] as int,
        currency: data['currency'] as String,
      ),
      categoryId: data['categoryId'] as String,
      paymentMethod: PaymentMethod.values.byName(
        data['paymentMethod'] as String,
      ),
      frequency: RecurringFrequency.values.byName(data['frequency'] as String),
      interval: data['interval'] as int,
      nextDueAt: (data['nextDueAt'] as Timestamp).toDate(),
      endAt: (data['endAt'] as Timestamp?)?.toDate(),
      reminderDaysBefore: data['reminderDaysBefore'] as int,
      active: data['active'] as bool,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
