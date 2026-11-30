import 'package:duitwise/features/groups/application/use_cases/record_group_expense_settlement.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_allocation.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_item.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_settlement.dart';
import 'package:duitwise/features/groups/domain/repositories/group_expense_repository.dart';
import 'package:duitwise/features/personal_transactions/domain/entities/personal_transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _FakeGroupExpenseRepository repository;
  late RecordGroupExpenseSettlement recordSettlement;

  setUp(() {
    repository = _FakeGroupExpenseRepository();
    recordSettlement = RecordGroupExpenseSettlement(repository);
  });

  test('records a valid settlement', () async {
    final settlement = _buildSettlement();

    await recordSettlement(settlement: settlement);

    expect(repository.recordCallCount, 1);
    expect(repository.savedSettlement, same(settlement));
  });

  test('rejects a settlement recorded by a non-payer', () async {
    final settlement = _buildSettlement(recordedBy: 'another-user');

    await expectLater(
      recordSettlement(settlement: settlement),
      throwsA(isA<StateError>()),
    );

    expect(repository.recordCallCount, 0);
  });

  test('rejects a payment made by the payer to themselves', () async {
    final settlement = _buildSettlement(participantId: 'payer-1');

    await expectLater(
      recordSettlement(settlement: settlement),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.recordCallCount, 0);
  });

  test('rejects a future payment date', () async {
    final settlement = _buildSettlement(
      paidAt: DateTime.now().add(const Duration(days: 1)),
    );

    await expectLater(
      recordSettlement(settlement: settlement),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.recordCallCount, 0);
  });
}

GroupExpenseSettlement _buildSettlement({
  String payerId = 'payer-1',
  String participantId = 'participant-1',
  String recordedBy = 'payer-1',
  DateTime? paidAt,
}) {
  return GroupExpenseSettlement(
    id: 'settlement-1',
    groupId: 'group-1',
    expenseId: 'expense-1',
    payerId: payerId,
    participantId: participantId,
    amountMinor: 1000,
    currency: 'MYR',
    paymentMethod: PaymentMethod.cash,
    paidAt: paidAt ?? DateTime(2026),
    recordedBy: recordedBy,
  );
}

class _FakeGroupExpenseRepository implements GroupExpenseRepository {
  int recordCallCount = 0;
  GroupExpenseSettlement? savedSettlement;

  @override
  Future<void> recordSettlement({
    required GroupExpenseSettlement settlement,
  }) async {
    recordCallCount++;
    savedSettlement = settlement;
  }

  @override
  Future<String> createGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<GroupExpense?> getGroupExpense({
    required String groupId,
    required String expenseId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<GroupExpenseAllocation>> getGroupExpenseAllocations({
    required String groupId,
    required String expenseId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<GroupExpenseItem>> getGroupExpenseItems({
    required String groupId,
    required String expenseId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> updateGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteGroupExpense({
    required String groupId,
    required String expenseId,
  }) {
    throw UnimplementedError();
  }

  @override
  Stream<List<GroupExpense>> watchGroupExpenses({required String groupId}) {
    throw UnimplementedError();
  }
}
