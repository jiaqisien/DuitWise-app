import 'package:duitwise/features/groups/domain/entities/group_enums.dart';
import 'package:duitwise/features/groups/domain/services/unequal_group_expense_split_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = UnequalGroupExpenseSplitCalculator();

  group('UnequalGroupExpenseSplitCalculator', () {
    test('allocates discount, tax, and service charge proportionally', () {
      final allocations = calculator.calculate(
        expenseId: 'expense-1',
        payerId: 'member-1',
        participantIds: const ['member-1', 'member-2'],
        subtotalSharesByParticipant: const {'member-1': 7000, 'member-2': 3000},
        subtotalMinor: 10000,
        discountMinor: 1000,
        taxMinor: 1001,
        serviceChargeMinor: 503,
      );

      expect(allocations, hasLength(2));

      final firstAllocation = allocations[0];
      expect(firstAllocation.userId, 'member-1');
      expect(firstAllocation.itemSubtotalMinor, 7000);
      expect(firstAllocation.discountMinor, 700);
      expect(firstAllocation.taxMinor, 701);
      expect(firstAllocation.serviceChargeMinor, 352);
      expect(firstAllocation.shareMinor, 7353);
      expect(firstAllocation.settledMinor, 7353);
      expect(firstAllocation.outstandingMinor, 0);
      expect(firstAllocation.status, GroupAllocationStatus.settled);

      final secondAllocation = allocations[1];
      expect(secondAllocation.userId, 'member-2');
      expect(secondAllocation.itemSubtotalMinor, 3000);
      expect(secondAllocation.discountMinor, 300);
      expect(secondAllocation.taxMinor, 300);
      expect(secondAllocation.serviceChargeMinor, 151);
      expect(secondAllocation.shareMinor, 3151);
      expect(secondAllocation.settledMinor, 0);
      expect(secondAllocation.outstandingMinor, 3151);
      expect(secondAllocation.status, GroupAllocationStatus.unpaid);

      expect(
        allocations.fold<int>(
          0,
          (total, allocation) => total + allocation.shareMinor,
        ),
        10504,
      );
    });

    test('rejects shares that do not equal the subtotal', () {
      expect(
        () => calculator.calculate(
          expenseId: 'expense-1',
          payerId: 'member-1',
          participantIds: const ['member-1', 'member-2'],
          subtotalSharesByParticipant: const {
            'member-1': 6000,
            'member-2': 3000,
          },
          subtotalMinor: 10000,
          taxMinor: 0,
          serviceChargeMinor: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a missing participant share', () {
      expect(
        () => calculator.calculate(
          expenseId: 'expense-1',
          payerId: 'member-1',
          participantIds: const ['member-1', 'member-2'],
          subtotalSharesByParticipant: const {'member-1': 10000},
          subtotalMinor: 10000,
          taxMinor: 0,
          serviceChargeMinor: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
