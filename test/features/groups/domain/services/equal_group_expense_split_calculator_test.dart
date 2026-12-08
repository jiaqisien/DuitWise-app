import 'package:duitwise/features/groups/domain/entities/group_enums.dart';
import 'package:duitwise/features/groups/domain/services/equal_group_expense_split_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = EqualGroupExpenseSplitCalculator();

  test('allocates a discount equally between participants', () {
    final allocations = calculator.calculate(
      expenseId: 'expense-1',
      payerId: 'member-1',
      participantIds: const ['member-1', 'member-2'],
      subtotalMinor: 10000,
      discountMinor: 1000,
      taxMinor: 600,
      serviceChargeMinor: 1000,
    );

    expect(allocations, hasLength(2));

    expect(allocations[0].itemSubtotalMinor, 5000);
    expect(allocations[0].discountMinor, 500);
    expect(allocations[0].shareMinor, 5300);
    expect(allocations[0].status, GroupAllocationStatus.settled);

    expect(allocations[1].itemSubtotalMinor, 5000);
    expect(allocations[1].discountMinor, 500);
    expect(allocations[1].shareMinor, 5300);
    expect(allocations[1].status, GroupAllocationStatus.unpaid);

    expect(
      allocations.fold<int>(
        0,
        (total, allocation) => total + allocation.shareMinor,
      ),
      10600,
    );
  });
}
