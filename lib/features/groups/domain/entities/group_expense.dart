import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import 'group_enums.dart';

class GroupExpense {
  GroupExpense({
    required this.id,
    required this.groupId,
    required this.payerId,
    required this.title,
    required this.categoryId,
    required List<String> participantIds,
    required this.splitMethod,
    required this.subtotalMinor,
    this.discountMinor = 0,
    required this.taxMinor,
    required this.serviceChargeMinor,
    required this.totalMinor,
    required this.currency,
    required this.paymentMethod,
    required this.occurredAt,
    required this.settlementStatus,
    required this.aiAssisted,
    required this.createdBy,
    this.note,
    this.createdAt,
    this.updatedAt,
  }) : participantIds = List.unmodifiable(participantIds),
       assert(groupId.isNotEmpty),
       assert(payerId.isNotEmpty),
       assert(title.trim().isNotEmpty),
       assert(categoryId.isNotEmpty),
       assert(participantIds.isNotEmpty),
       assert(participantIds.contains(payerId) || payerId.isNotEmpty),
       assert(subtotalMinor >= 0),
       assert(discountMinor >= 0),
       assert(discountMinor <= subtotalMinor),
       assert(taxMinor >= 0),
       assert(serviceChargeMinor >= 0),
       assert(totalMinor > 0),
       assert(
         totalMinor ==
             subtotalMinor - discountMinor + taxMinor + serviceChargeMinor,
       ),
       assert(currency.isNotEmpty),
       assert(createdBy.isNotEmpty);

  final String id;
  final String groupId;
  final String payerId;
  final String title;
  final String categoryId;
  final List<String> participantIds;
  final GroupExpenseSplitMethod splitMethod;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final int totalMinor;
  final String currency;
  final PaymentMethod paymentMethod;
  final DateTime occurredAt;
  final String? note;
  final GroupExpenseSettlementStatus settlementStatus;
  final bool aiAssisted;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
