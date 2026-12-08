import 'package:duitwise/features/groups/domain/entities/group_enums.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_item.dart';
import 'package:duitwise/features/groups/domain/services/line_item_group_expense_split_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = LineItemGroupExpenseSplitCalculator();

  group('LineItemGroupExpenseSplitCalculator', () {
    test('calculates participant shares from assigned items', () {
      const items = [
        GroupExpenseItem(
          id: 'item-1',
          expenseId: 'expense-1',
          name: 'Main meal',
          quantity: 1,
          unitAmountMinor: 6000,
          subtotalMinor: 6000,
          categoryId: 'dining',
          aiSuggested: false,
          participantIds: ['member-1'],
        ),
        GroupExpenseItem(
          id: 'item-2',
          expenseId: 'expense-1',
          name: 'Shared dessert',
          quantity: 1,
          unitAmountMinor: 4000,
          subtotalMinor: 4000,
          categoryId: 'dining',
          aiSuggested: false,
          participantIds: ['member-1', 'member-2'],
        ),
      ];

      final allocations = calculator.calculate(
        expenseId: 'expense-1',
        payerId: 'member-1',
        participantIds: const ['member-1', 'member-2'],
        items: items,
        subtotalMinor: 10000,
        discountMinor: 1000,
        taxMinor: 1000,
        serviceChargeMinor: 500,
      );

      expect(allocations, hasLength(2));

      final firstAllocation = allocations[0];
      expect(firstAllocation.userId, 'member-1');
      expect(firstAllocation.itemSubtotalMinor, 8000);
      expect(firstAllocation.discountMinor, 800);
      expect(firstAllocation.taxMinor, 800);
      expect(firstAllocation.serviceChargeMinor, 400);
      expect(firstAllocation.shareMinor, 8400);
      expect(firstAllocation.settledMinor, 8400);
      expect(firstAllocation.outstandingMinor, 0);
      expect(firstAllocation.status, GroupAllocationStatus.settled);

      final secondAllocation = allocations[1];
      expect(secondAllocation.userId, 'member-2');
      expect(secondAllocation.itemSubtotalMinor, 2000);
      expect(secondAllocation.discountMinor, 200);
      expect(secondAllocation.taxMinor, 200);
      expect(secondAllocation.serviceChargeMinor, 100);
      expect(secondAllocation.shareMinor, 2100);
      expect(secondAllocation.settledMinor, 0);
      expect(secondAllocation.outstandingMinor, 2100);
      expect(secondAllocation.status, GroupAllocationStatus.unpaid);

      expect(
        allocations.fold<int>(
          0,
          (total, allocation) => total + allocation.shareMinor,
        ),
        10500,
      );
    });

    test('rejects an item without assigned participants', () {
      const items = [
        GroupExpenseItem(
          id: 'item-1',
          expenseId: 'expense-1',
          name: 'Main meal',
          quantity: 1,
          unitAmountMinor: 10000,
          subtotalMinor: 10000,
          categoryId: 'dining',
          aiSuggested: false,
        ),
      ];

      expect(
        () => calculator.calculate(
          expenseId: 'expense-1',
          payerId: 'member-1',
          participantIds: const ['member-1'],
          items: items,
          subtotalMinor: 10000,
          taxMinor: 0,
          serviceChargeMinor: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a selected participant without an assigned item', () {
      const items = [
        GroupExpenseItem(
          id: 'item-1',
          expenseId: 'expense-1',
          name: 'Main meal',
          quantity: 1,
          unitAmountMinor: 10000,
          subtotalMinor: 10000,
          categoryId: 'dining',
          aiSuggested: false,
          participantIds: ['member-1'],
        ),
      ];

      expect(
        () => calculator.calculate(
          expenseId: 'expense-1',
          payerId: 'member-1',
          participantIds: const ['member-1', 'member-2'],
          items: items,
          subtotalMinor: 10000,
          taxMinor: 0,
          serviceChargeMinor: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
