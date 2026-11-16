import 'package:duitwise/features/groups/application/use_cases/create_group_expense.dart';
import 'package:duitwise/features/groups/domain/entities/group_enums.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_allocation.dart';
import 'package:duitwise/features/groups/domain/repositories/group_expense_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _FakeGroupExpenseRepository repository;
  late CreateGroupExpense createGroupExpense;
  late GroupExpense expense;

  setUp(() {
    repository = _FakeGroupExpenseRepository();
    createGroupExpense = CreateGroupExpense(repository);
    expense = _buildExpense();
  });

  test('creates an expense when the allocations are valid', () async {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final expenseId = await createGroupExpense(
      expense: expense,
      allocations: allocations,
    );

    expect(expenseId, 'expense-1');
    expect(repository.createCallCount, 1);
    expect(repository.savedExpense, same(expense));
    expect(repository.savedAllocations, same(allocations));
  });

  test('rejects an empty allocation list', () {
    expect(
      () => createGroupExpense(expense: expense, allocations: const []),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects duplicate participant allocations', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-1'),
    ];

    expect(
      () => createGroupExpense(expense: expense, allocations: allocations),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects allocations that do not match the participants', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-3'),
    ];

    expect(
      () => createGroupExpense(expense: expense, allocations: allocations),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects an allocated total that differs from the expense total', () {
    final allocations = [
      _buildAllocation(userId: 'user-1', amountMinor: 400),
      _buildAllocation(userId: 'user-2', amountMinor: 500),
    ];

    expect(
      () => createGroupExpense(expense: expense, allocations: allocations),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects an allocation linked to another expense', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(expenseId: 'expense-2', userId: 'user-2'),
    ];

    expect(
      () => createGroupExpense(expense: expense, allocations: allocations),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });
}

GroupExpense _buildExpense() {
  return GroupExpense(
    id: 'expense-1',
    groupId: 'group-1',
    payerId: 'user-1',
    title: 'Dinner',
    participantIds: const ['user-1', 'user-2'],
    splitMethod: GroupExpenseSplitMethod.equal,
    subtotalMinor: 1000,
    taxMinor: 0,
    serviceChargeMinor: 0,
    totalMinor: 1000,
    currency: 'MYR',
    occurredAt: DateTime(2026, 11, 16),
    settlementStatus: GroupExpenseSettlementStatus.unsettled,
    aiAssisted: false,
    createdBy: 'user-1',
  );
}

GroupExpenseAllocation _buildAllocation({
  String expenseId = 'expense-1',
  required String userId,
  int amountMinor = 500,
}) {
  return GroupExpenseAllocation(
    expenseId: expenseId,
    userId: userId,
    itemSubtotalMinor: amountMinor,
    taxMinor: 0,
    serviceChargeMinor: 0,
    shareMinor: amountMinor,
    settledMinor: 0,
    outstandingMinor: amountMinor,
    status: GroupAllocationStatus.unpaid,
  );
}

class _FakeGroupExpenseRepository implements GroupExpenseRepository {
  int createCallCount = 0;
  GroupExpense? savedExpense;
  List<GroupExpenseAllocation>? savedAllocations;

  @override
  Future<String> createGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
  }) async {
    createCallCount++;
    savedExpense = expense;
    savedAllocations = allocations;

    return expense.id;
  }

  @override
  Future<GroupExpense?> getGroupExpense({
    required String groupId,
    required String expenseId,
  }) async {
    return null;
  }

  @override
  Stream<List<GroupExpense>> watchGroupExpenses({required String groupId}) {
    return Stream.value(const <GroupExpense>[]);
  }
}
