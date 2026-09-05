import '../../../../core/domain/value_objects/money.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import 'recurring_expense_enums.dart';

class RecurringExpense {
  RecurringExpense({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.paymentMethod,
    required this.frequency,
    required this.interval,
    required this.nextDueAt,
    required this.reminderDaysBefore,
    required this.active,
    this.endAt,
    this.createdAt,
    this.updatedAt,
  }) : assert(ownerId != ''),
       assert(title != ''),
       assert(amount.minorUnits > 0),
       assert(interval > 0),
       assert(reminderDaysBefore >= 0);

  final String id;
  final String ownerId;
  final String title;
  final Money amount;
  final String categoryId;
  final PaymentMethod paymentMethod;
  final RecurringFrequency frequency;
  final int interval;
  final DateTime nextDueAt;
  final DateTime? endAt;
  final int reminderDaysBefore;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
