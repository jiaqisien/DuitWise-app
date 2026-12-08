import 'group_enums.dart';

class GroupExpenseAllocation {
  const GroupExpenseAllocation({
    required this.expenseId,
    required this.userId,
    required this.itemSubtotalMinor,
    this.discountMinor = 0,
    required this.taxMinor,
    required this.serviceChargeMinor,
    required this.shareMinor,
    required this.settledMinor,
    required this.outstandingMinor,
    required this.status,
    this.updatedAt,
  }) : assert(expenseId != ''),
       assert(userId != ''),
       assert(itemSubtotalMinor >= 0),
       assert(discountMinor >= 0),
       assert(discountMinor <= itemSubtotalMinor),
       assert(taxMinor >= 0),
       assert(serviceChargeMinor >= 0),
       assert(shareMinor >= 0),
       assert(settledMinor >= 0),
       assert(outstandingMinor >= 0),
       assert(
         shareMinor ==
             itemSubtotalMinor -
                 discountMinor +
                 taxMinor +
                 serviceChargeMinor,
       ),
       assert(settledMinor + outstandingMinor == shareMinor);

  final String expenseId;
  final String userId;
  final int itemSubtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final int shareMinor;
  final int settledMinor;
  final int outstandingMinor;
  final GroupAllocationStatus status;
  final DateTime? updatedAt;
}
