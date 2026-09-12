import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/domain/value_objects/money.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/budget_enums.dart';

abstract final class BudgetMapper {
  static Map<String, Object?> toFirestore(Budget budget) {
    return {
      'ownerId': budget.ownerId,
      'name': budget.name,
      'categoryId': budget.categoryId,
      'periodType': budget.periodType.name,
      'startAt': Timestamp.fromDate(budget.startAt),
      'endAt': Timestamp.fromDate(budget.endAt),
      'limitMinor': budget.limit.minorUnits,
      'currency': budget.limit.currency,
      'alertThreshold': budget.alertThresholdPercentage,
      'active': budget.active,
    };
  }

  static Budget fromFirestore(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();

    if (data == null) {
      throw StateError('Budget ${document.id} does not contain data.');
    }

    return Budget(
      id: document.id,
      ownerId: data['ownerId'] as String,
      name: data['name'] as String,
      categoryId: data['categoryId'] as String?,
      periodType: BudgetPeriodType.values.byName(data['periodType'] as String),
      startAt: (data['startAt'] as Timestamp).toDate(),
      endAt: (data['endAt'] as Timestamp).toDate(),
      limit: Money(
        minorUnits: data['limitMinor'] as int,
        currency: data['currency'] as String,
      ),
      alertThresholdPercentage: data['alertThreshold'] as int,
      active: data['active'] as bool,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
