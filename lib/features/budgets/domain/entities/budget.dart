import '../../../../core/domain/value_objects/money.dart';
import 'budget_enums.dart';

class Budget {
  Budget({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.limit,
    required this.periodType,
    required this.startAt,
    required this.endAt,
    required this.alertThresholdPercentage,
    required this.active,
    this.categoryId,
    this.createdAt,
    this.updatedAt,
  }) : assert(ownerId != ''),
       assert(name != ''),
       assert(limit.minorUnits > 0),
       assert(alertThresholdPercentage > 0),
       assert(alertThresholdPercentage <= 100),
       assert(!endAt.isBefore(startAt));

  final String id;
  final String ownerId;
  final String name;
  final String? categoryId;
  final Money limit;
  final BudgetPeriodType periodType;
  final DateTime startAt;
  final DateTime endAt;
  final int alertThresholdPercentage;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
