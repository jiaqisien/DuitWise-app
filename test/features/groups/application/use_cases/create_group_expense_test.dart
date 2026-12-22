import 'package:duitwise/features/groups/application/use_cases/create_group_expense.dart';
import 'package:duitwise/features/groups/domain/entities/group_enums.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_allocation.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_item.dart';
import 'package:duitwise/features/groups/domain/repositories/group_expense_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:duitwise/features/personal_transactions/domain/entities/personal_transaction_enums.dart';
import 'package:duitwise/features/groups/domain/entities/group_expense_settlement.dart';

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

    const items = <GroupExpenseItem>[];

    final expenseId = await createGroupExpense(
      expense: expense,
      allocations: allocations,
      items: items,
    );

    expect(expenseId, 'expense-1');
    expect(repository.createCallCount, 1);
    expect(repository.savedExpense, same(expense));
    expect(repository.savedAllocations, same(allocations));
    expect(repository.savedItems, same(items));
  });

  test('creates an expense with valid items', () async {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final items = [_buildItem()];

    final expenseId = await createGroupExpense(
      expense: expense,
      allocations: allocations,
      items: items,
    );

    expect(expenseId, 'expense-1');
    expect(repository.savedItems, same(items));
  });

  test('rejects an empty allocation list', () {
    expect(
      () => createGroupExpense(
        expense: expense,
        allocations: const [],
        items: const [],
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects more than 25 participants', () {
    final participantIds = List.generate(
      26,
      (index) => 'user-$index',
      growable: false,
    );
    final oversizedExpense = _buildExpense(participantIds: participantIds);
    final allocations = participantIds
        .map(
          (participantId) => _buildAllocation(
            userId: participantId,
            amountMinor: participantId == participantIds.last ? 975 : 1,
          ),
        )
        .toList(growable: false);

    expect(
      () => createGroupExpense(
        expense: oversizedExpense,
        allocations: allocations,
        items: const [],
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('accepts exactly 25 participants', () async {
    final participantIds = List.generate(
      25,
      (index) => 'user-$index',
      growable: false,
    );
    final maximumSizeExpense = _buildExpense(participantIds: participantIds);
    final allocations = participantIds
        .map(
          (participantId) => _buildAllocation(
            userId: participantId,
            amountMinor: participantId == participantIds.last ? 976 : 1,
          ),
        )
        .toList(growable: false);

    final expenseId = await createGroupExpense(
      expense: maximumSizeExpense,
      allocations: allocations,
      items: const [],
    );

    expect(expenseId, 'expense-1');
    expect(repository.createCallCount, 1);
  });

  test('rejects duplicate participant allocations', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-1'),
    ];

    expect(
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: const [],
      ),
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
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: const [],
      ),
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
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: const [],
      ),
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
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: const [],
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects duplicate expense item identifiers', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final items = [
      _buildItem(unitAmountMinor: 250, subtotalMinor: 500),
      _buildItem(unitAmountMinor: 250, subtotalMinor: 500),
    ];

    expect(
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: items,
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects an item linked to another expense', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final items = [_buildItem(expenseId: 'expense-2')];

    expect(
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: items,
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('rejects an item subtotal that differs from the expense subtotal', () {
    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final items = [
      _buildItem(quantity: 1, unitAmountMinor: 900, subtotalMinor: 900),
    ];

    expect(
      () => createGroupExpense(
        expense: expense,
        allocations: allocations,
        items: items,
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });

  test('creates a line-item expense with valid assignments', () async {
    final lineItemExpense = _buildExpense(
      splitMethod: GroupExpenseSplitMethod.lineItem,
    );

    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final items = [
      _buildItem(participantIds: const ['user-1', 'user-2']),
    ];

    final expenseId = await createGroupExpense(
      expense: lineItemExpense,
      allocations: allocations,
      items: items,
    );

    expect(expenseId, 'expense-1');
    expect(repository.createCallCount, 1);
    expect(repository.savedItems, same(items));
  });

  test('rejects a line-item expense with an unassigned participant', () {
    final lineItemExpense = _buildExpense(
      splitMethod: GroupExpenseSplitMethod.lineItem,
    );

    final allocations = [
      _buildAllocation(userId: 'user-1'),
      _buildAllocation(userId: 'user-2'),
    ];

    final items = [
      _buildItem(participantIds: const ['user-1']),
    ];

    expect(
      () => createGroupExpense(
        expense: lineItemExpense,
        allocations: allocations,
        items: items,
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(repository.createCallCount, 0);
  });
}

GroupExpense _buildExpense({
  GroupExpenseSplitMethod splitMethod = GroupExpenseSplitMethod.equal,
  List<String> participantIds = const ['user-1', 'user-2'],
}) {
  return GroupExpense(
    id: 'expense-1',
    groupId: 'group-1',
    payerId: 'user-1',
    title: 'Dinner',
    categoryId: 'expense_food',
    participantIds: participantIds,
    splitMethod: splitMethod,
    subtotalMinor: 1000,
    taxMinor: 0,
    serviceChargeMinor: 0,
    totalMinor: 1000,
    currency: 'MYR',
    paymentMethod: PaymentMethod.cash,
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

GroupExpenseItem _buildItem({
  String id = 'item-1',
  String expenseId = 'expense-1',
  int quantity = 2,
  int unitAmountMinor = 500,
  int subtotalMinor = 1000,
  List<String> participantIds = const [],
}) {
  return GroupExpenseItem(
    id: id,
    expenseId: expenseId,
    name: 'Meal',
    quantity: quantity,
    unitAmountMinor: unitAmountMinor,
    subtotalMinor: subtotalMinor,
    categoryId: 'expense_food',
    aiSuggested: false,
    participantIds: participantIds,
  );
}

class _FakeGroupExpenseRepository implements GroupExpenseRepository {
  int createCallCount = 0;
  GroupExpense? savedExpense;
  List<GroupExpenseAllocation>? savedAllocations;
  List<GroupExpenseItem>? savedItems;

  @override
  Future<String> createGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) async {
    createCallCount++;
    savedExpense = expense;
    savedAllocations = allocations;
    savedItems = items;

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
  Future<List<GroupExpenseItem>> getGroupExpenseItems({
    required String groupId,
    required String expenseId,
  }) async {
    return const <GroupExpenseItem>[];
  }

  @override
  Future<List<GroupExpenseAllocation>> getGroupExpenseAllocations({
    required String groupId,
    required String expenseId,
  }) async {
    return const <GroupExpenseAllocation>[];
  }

  @override
  Future<void> updateGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) async {}

  @override
  Future<void> deleteGroupExpense({
    required String groupId,
    required String expenseId,
  }) async {}

  @override
  Future<void> recordSettlement({
    required GroupExpenseSettlement settlement,
  }) async {}

  @override
  Stream<List<GroupExpense>> watchGroupExpenses({required String groupId}) {
    return Stream.value(const <GroupExpense>[]);
  }
}
