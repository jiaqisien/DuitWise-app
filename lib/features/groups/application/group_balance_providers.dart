// These providers calculate group balances and their expense breakdowns.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/group_expense.dart';
import '../domain/entities/group_expense_allocation.dart';
import '../domain/entities/group_participant_balance.dart';
import 'group_expense_providers.dart';
import 'group_providers.dart';

typedef GroupBalanceBreakdownReference = ({
  String groupId,
  String participantId,
});

enum GroupBalanceBreakdownType { owes, receivable }

class GroupBalanceBreakdownItem {
  const GroupBalanceBreakdownItem({
    required this.expense,
    required this.allocation,
    required this.type,
    required this.counterpartyId,
  });

  final GroupExpense expense;
  final GroupExpenseAllocation allocation;
  final GroupBalanceBreakdownType type;
  final String counterpartyId;
}

final groupBalanceSummaryProvider = FutureProvider.autoDispose
    .family<List<GroupParticipantBalance>, String>((ref, groupId) async {
      final expenses = await ref.watch(groupExpensesProvider(groupId).future);

      final guests = await ref.watch(groupGuestsProvider(groupId).future);

      final repository = ref.watch(groupExpenseRepositoryProvider);

      final linkedGuestIds = <String, String>{};

      for (final guest in guests) {
        final linkedUserId = guest.linkedUserId;

        if (linkedUserId != null) {
          linkedGuestIds[guest.guestId] = linkedUserId;
        }
      }

      final allocationGroups = await Future.wait(
        expenses.map((expense) {
          return repository.getGroupExpenseAllocations(
            groupId: groupId,
            expenseId: expense.id,
          );
        }),
      );

      final amountsOwed = <String, int>{};
      final amountsReceivable = <String, int>{};

      for (var index = 0; index < expenses.length; index++) {
        final expense = expenses[index];
        final allocations = allocationGroups[index];

        for (final allocation in allocations) {
          if (allocation.userId == expense.payerId ||
              allocation.outstandingMinor <= 0) {
            continue;
          }

          final participantId =
              linkedGuestIds[allocation.userId] ?? allocation.userId;

          final payerId = linkedGuestIds[expense.payerId] ?? expense.payerId;

          amountsOwed.update(
            participantId,
            (amount) => amount + allocation.outstandingMinor,
            ifAbsent: () => allocation.outstandingMinor,
          );

          amountsReceivable.update(
            payerId,
            (amount) => amount + allocation.outstandingMinor,
            ifAbsent: () => allocation.outstandingMinor,
          );
        }
      }

      final participantIds = <String>{
        ...amountsOwed.keys,
        ...amountsReceivable.keys,
      };

      final balances = participantIds
          .map(
            (participantId) => GroupParticipantBalance(
              participantId: participantId,
              owesMinor: amountsOwed[participantId] ?? 0,
              receivableMinor: amountsReceivable[participantId] ?? 0,
            ),
          )
          .toList(growable: false);

      balances.sort((first, second) {
        return second.netMinor.compareTo(first.netMinor);
      });

      return balances;
    });

final groupBalanceBreakdownProvider = FutureProvider.autoDispose
    .family<List<GroupBalanceBreakdownItem>, GroupBalanceBreakdownReference>((
      ref,
      reference,
    ) async {
      final expenses = await ref.watch(
        groupExpensesProvider(reference.groupId).future,
      );

      final guests = await ref.watch(
        groupGuestsProvider(reference.groupId).future,
      );

      final linkedGuestIds = <String, String>{};

      for (final guest in guests) {
        final linkedUserId = guest.linkedUserId;

        if (linkedUserId != null) {
          linkedGuestIds[guest.guestId] = linkedUserId;
        }
      }

      final repository = ref.watch(groupExpenseRepositoryProvider);

      final allocationGroups = await Future.wait(
        expenses.map((expense) {
          return repository.getGroupExpenseAllocations(
            groupId: reference.groupId,
            expenseId: expense.id,
          );
        }),
      );

      final items = <GroupBalanceBreakdownItem>[];

      for (var index = 0; index < expenses.length; index++) {
        final expense = expenses[index];
        final payerId = linkedGuestIds[expense.payerId] ?? expense.payerId;

        for (final allocation in allocationGroups[index]) {
          if (allocation.userId == expense.payerId ||
              allocation.outstandingMinor <= 0) {
            continue;
          }

          final participantId =
              linkedGuestIds[allocation.userId] ?? allocation.userId;

          if (participantId == reference.participantId) {
            items.add(
              GroupBalanceBreakdownItem(
                expense: expense,
                allocation: allocation,
                type: GroupBalanceBreakdownType.owes,
                counterpartyId: expense.payerId,
              ),
            );
          }

          if (payerId == reference.participantId) {
            items.add(
              GroupBalanceBreakdownItem(
                expense: expense,
                allocation: allocation,
                type: GroupBalanceBreakdownType.receivable,
                counterpartyId: allocation.userId,
              ),
            );
          }
        }
      }

      items.sort(
        (first, second) =>
            second.expense.occurredAt.compareTo(first.expense.occurredAt),
      );

      return items;
    });
