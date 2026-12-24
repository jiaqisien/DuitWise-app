// This controller coordinates group expense changes and settlement recording.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/domain/constants/money_limits.dart';
import '../../authentication/application/authentication_providers.dart';
import '../../receipt_processing/domain/entities/receipt_line_item.dart';
import '../domain/entities/group_enums.dart';
import '../domain/entities/group_expense.dart';
import '../domain/entities/group_expense_item.dart';
import '../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import 'group_expense_providers.dart';
import 'group_providers.dart';
import 'use_cases/create_group_expense.dart';
import '../domain/entities/group_expense_settlement.dart';
import '../../personal_transactions/domain/entities/transaction_category.dart';

final groupExpenseControllerProvider =
    AsyncNotifierProvider<GroupExpenseController, void>(
      GroupExpenseController.new,
    );

class GroupExpenseController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createExpense({
    required String groupId,
    required String title,
    required String categoryId,
    required String payerId,
    required List<String> participantIds,
    GroupExpenseSplitMethod splitMethod = GroupExpenseSplitMethod.equal,
    Map<String, int> unequalSubtotalShares = const {},
    Map<int, List<String>> lineItemParticipantIds = const {},
    required int subtotalMinor,
    int discountMinor = 0,
    required int taxMinor,
    required int serviceChargeMinor,
    required String currency,
    required PaymentMethod paymentMethod,
    required DateTime occurredAt,
    required List<ReceiptLineItem> lineItems,
    required bool aiAssisted,
    String? note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final authenticatedUser = ref.read(authenticationStateProvider).value;

      if (authenticatedUser == null) {
        throw StateError('The user must be signed in.');
      }

      final trimmedTitle = title.trim();

      if (groupId.isEmpty) {
        throw ArgumentError('The group is required.');
      }

      if (trimmedTitle.isEmpty) {
        throw ArgumentError('The expense title is required.');
      }

      if (!PredefinedTransactionCategories.isValid(
        categoryId: categoryId,
        type: PersonalTransactionType.expense,
      )) {
        throw ArgumentError('Select a valid expense category.');
      }

      if (payerId.isEmpty) {
        throw ArgumentError('The payer is required.');
      }

      if (participantIds.isEmpty) {
        throw ArgumentError('Select at least one participant.');
      }

      if (participantIds.length > CreateGroupExpense.maximumParticipants) {
        throw ArgumentError(
          'Select no more than '
          '${CreateGroupExpense.maximumParticipants} participants.',
        );
      }

      final uniqueParticipantIds = participantIds.toSet().toList();

      if (uniqueParticipantIds.length != participantIds.length) {
        throw ArgumentError('A participant was selected more than once.');
      }

      if (subtotalMinor <= 0) {
        throw ArgumentError('The expense amount must be greater than zero.');
      }

      if (discountMinor < 0 || discountMinor > subtotalMinor) {
        throw ArgumentError('The discount must be between zero and subtotal.');
      }

      if (taxMinor < 0 || serviceChargeMinor < 0) {
        throw ArgumentError('Tax and service charge cannot be negative.');
      }

      final totalMinor =
          subtotalMinor - discountMinor + taxMinor + serviceChargeMinor;

      if (totalMinor > MoneyLimits.maximumMinorUnits) {
        throw ArgumentError('The expense amount is too large.');
      }

      final membersValue = ref.read(groupMembersProvider(groupId));
      final members = membersValue.value;

      if (members == null) {
        throw StateError('The group members are still loading.');
      }

      final activeMemberIds = members
          .where((member) => member.status == GroupMemberStatus.active)
          .map((member) => member.userId)
          .toSet();
      final guestsValue = ref.read(groupGuestsProvider(groupId));

      final guests = guestsValue.value;

      if (guests == null) {
        throw StateError('The guest participants are still loading.');
      }

      final activeGuestIds = guests
          .where((guest) => guest.active)
          .map((guest) => guest.guestId)
          .toSet();

      final validParticipantIds = {...activeMemberIds, ...activeGuestIds};

      if (!activeMemberIds.contains(authenticatedUser.uid)) {
        throw StateError('You are not an active member of this group.');
      }

      if (!activeMemberIds.contains(payerId)) {
        throw ArgumentError('The selected payer is not an active member.');
      }

      if (!validParticipantIds.containsAll(uniqueParticipantIds)) {
        throw ArgumentError(
          'Every participant must be an active group member or guest.',
        );
      }

      const uuid = Uuid();
      final expenseId = uuid.v4();

      final items = List<GroupExpenseItem>.generate(lineItems.length, (index) {
        final lineItem = lineItems[index];

        return GroupExpenseItem(
          id: uuid.v4(),
          expenseId: expenseId,
          name: lineItem.name,
          quantity: lineItem.quantity,
          unitAmountMinor: lineItem.unitAmountMinor,
          subtotalMinor: lineItem.subtotalMinor,
          categoryId: lineItem.categoryId,
          aiSuggested: lineItem.aiSuggested,
          participantIds: splitMethod == GroupExpenseSplitMethod.lineItem
              ? List<String>.unmodifiable(
                  lineItemParticipantIds[index] ?? const <String>[],
                )
              : const <String>[],
        );
      }, growable: false);

      final allocations = switch (splitMethod) {
        GroupExpenseSplitMethod.equal =>
          ref
              .read(equalGroupExpenseSplitCalculatorProvider)
              .calculate(
                expenseId: expenseId,
                payerId: payerId,
                participantIds: uniqueParticipantIds,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                serviceChargeMinor: serviceChargeMinor,
              ),
        GroupExpenseSplitMethod.unequal =>
          ref
              .read(unequalGroupExpenseSplitCalculatorProvider)
              .calculate(
                expenseId: expenseId,
                payerId: payerId,
                participantIds: uniqueParticipantIds,
                subtotalSharesByParticipant: unequalSubtotalShares,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                serviceChargeMinor: serviceChargeMinor,
              ),
        GroupExpenseSplitMethod.lineItem =>
          ref
              .read(lineItemGroupExpenseSplitCalculatorProvider)
              .calculate(
                expenseId: expenseId,
                payerId: payerId,
                participantIds: uniqueParticipantIds,
                items: items,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                serviceChargeMinor: serviceChargeMinor,
              ),
      };

      final isFullySettled = allocations.every(
        (allocation) => allocation.outstandingMinor == 0,
      );

      final trimmedNote = note?.trim();

      final expense = GroupExpense(
        id: expenseId,
        groupId: groupId,
        payerId: payerId,
        title: trimmedTitle,
        categoryId: categoryId,
        participantIds: uniqueParticipantIds,
        splitMethod: splitMethod,
        subtotalMinor: subtotalMinor,
        discountMinor: discountMinor,
        taxMinor: taxMinor,
        serviceChargeMinor: serviceChargeMinor,
        totalMinor: totalMinor,
        currency: currency,
        paymentMethod: paymentMethod,
        occurredAt: occurredAt,
        note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        settlementStatus: isFullySettled
            ? GroupExpenseSettlementStatus.settled
            : GroupExpenseSettlementStatus.unsettled,
        aiAssisted:
            aiAssisted || lineItems.any((lineItem) => lineItem.aiSuggested),
        createdBy: authenticatedUser.uid,
      );

      await ref.read(createGroupExpenseProvider)(
        expense: expense,
        allocations: allocations,
        items: items,
      );

      try {
        await ref
            .read(groupNotificationDataSourceProvider)
            .notifyExpenseCreated(groupId: groupId, expenseId: expenseId);
      } catch (error) {
        debugPrint('Group expense notification error: $error');
      }
    });

    if (!state.hasError) {
      ref.invalidate(groupExpensesProvider(groupId));
    }

    return !state.hasError;
  }

  Future<bool> updateExpense({
    required GroupExpense existingExpense,
    required String title,
    required String categoryId,
    required List<String> participantIds,
    required GroupExpenseSplitMethod splitMethod,
    Map<String, int> unequalSubtotalShares = const {},
    Map<int, List<String>> lineItemParticipantIds = const {},
    required int subtotalMinor,
    int discountMinor = 0,
    required int taxMinor,
    required int serviceChargeMinor,
    required PaymentMethod paymentMethod,
    required DateTime occurredAt,
    required List<ReceiptLineItem> lineItems,
    required bool aiAssisted,
    String? note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final authenticatedUser = ref.read(authenticationStateProvider).value;

      if (authenticatedUser == null) {
        throw StateError('The user must be signed in.');
      }

      if (authenticatedUser.uid != existingExpense.payerId) {
        throw StateError('Only the expense payer can edit this expense.');
      }

      if (existingExpense.settlementStatus !=
          GroupExpenseSettlementStatus.unsettled) {
        throw StateError('An expense with recorded payments cannot be edited.');
      }

      final trimmedTitle = title.trim();

      if (trimmedTitle.isEmpty) {
        throw ArgumentError('The expense title is required.');
      }

      if (!PredefinedTransactionCategories.isValid(
        categoryId: categoryId,
        type: PersonalTransactionType.expense,
      )) {
        throw ArgumentError('Select a valid expense category.');
      }

      if (participantIds.isEmpty) {
        throw ArgumentError('Select at least one participant.');
      }

      final uniqueParticipantIds = participantIds.toSet().toList();

      if (uniqueParticipantIds.length != participantIds.length) {
        throw ArgumentError('A participant was selected more than once.');
      }

      if (subtotalMinor <= 0) {
        throw ArgumentError('The expense amount must be greater than zero.');
      }

      if (discountMinor < 0 || discountMinor > subtotalMinor) {
        throw ArgumentError('The discount must be between zero and subtotal.');
      }

      if (taxMinor < 0 || serviceChargeMinor < 0) {
        throw ArgumentError('Tax and service charge cannot be negative.');
      }

      final totalMinor =
          subtotalMinor - discountMinor + taxMinor + serviceChargeMinor;

      if (totalMinor > MoneyLimits.maximumMinorUnits) {
        throw ArgumentError('The expense amount is too large.');
      }

      final members = ref
          .read(groupMembersProvider(existingExpense.groupId))
          .value;

      if (members == null) {
        throw StateError('The group members are still loading.');
      }

      final guests = ref
          .read(groupGuestsProvider(existingExpense.groupId))
          .value;

      if (guests == null) {
        throw StateError('The guest participants are still loading.');
      }

      final activeMemberIds = members
          .where((member) => member.status == GroupMemberStatus.active)
          .map((member) => member.userId)
          .toSet();

      final activeGuestIds = guests
          .where((guest) => guest.active)
          .map((guest) => guest.guestId)
          .toSet();

      final validParticipantIds = {...activeMemberIds, ...activeGuestIds};

      if (!activeMemberIds.contains(existingExpense.payerId)) {
        throw StateError('The expense payer is not an active member.');
      }

      if (!validParticipantIds.containsAll(uniqueParticipantIds)) {
        throw ArgumentError(
          'Every participant must be an active member or guest.',
        );
      }

      const uuid = Uuid();

      final items = List<GroupExpenseItem>.generate(lineItems.length, (index) {
        final lineItem = lineItems[index];

        return GroupExpenseItem(
          id: uuid.v4(),
          expenseId: existingExpense.id,
          name: lineItem.name,
          quantity: lineItem.quantity,
          unitAmountMinor: lineItem.unitAmountMinor,
          subtotalMinor: lineItem.subtotalMinor,
          categoryId: lineItem.categoryId,
          aiSuggested: lineItem.aiSuggested,
          participantIds: splitMethod == GroupExpenseSplitMethod.lineItem
              ? List<String>.unmodifiable(
                  lineItemParticipantIds[index] ?? const <String>[],
                )
              : const <String>[],
        );
      }, growable: false);

      final allocations = switch (splitMethod) {
        GroupExpenseSplitMethod.equal =>
          ref
              .read(equalGroupExpenseSplitCalculatorProvider)
              .calculate(
                expenseId: existingExpense.id,
                payerId: existingExpense.payerId,
                participantIds: uniqueParticipantIds,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                serviceChargeMinor: serviceChargeMinor,
              ),
        GroupExpenseSplitMethod.unequal =>
          ref
              .read(unequalGroupExpenseSplitCalculatorProvider)
              .calculate(
                expenseId: existingExpense.id,
                payerId: existingExpense.payerId,
                participantIds: uniqueParticipantIds,
                subtotalSharesByParticipant: unequalSubtotalShares,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                serviceChargeMinor: serviceChargeMinor,
              ),
        GroupExpenseSplitMethod.lineItem =>
          ref
              .read(lineItemGroupExpenseSplitCalculatorProvider)
              .calculate(
                expenseId: existingExpense.id,
                payerId: existingExpense.payerId,
                participantIds: uniqueParticipantIds,
                items: items,
                subtotalMinor: subtotalMinor,
                discountMinor: discountMinor,
                taxMinor: taxMinor,
                serviceChargeMinor: serviceChargeMinor,
              ),
      };

      final trimmedNote = note?.trim();

      final updatedExpense = GroupExpense(
        id: existingExpense.id,
        groupId: existingExpense.groupId,
        payerId: existingExpense.payerId,
        title: trimmedTitle,
        categoryId: categoryId,
        participantIds: uniqueParticipantIds,
        splitMethod: splitMethod,
        subtotalMinor: subtotalMinor,
        discountMinor: discountMinor,
        taxMinor: taxMinor,
        serviceChargeMinor: serviceChargeMinor,
        totalMinor: totalMinor,
        currency: existingExpense.currency,
        paymentMethod: paymentMethod,
        occurredAt: occurredAt,
        note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        settlementStatus: GroupExpenseSettlementStatus.unsettled,
        aiAssisted:
            aiAssisted || lineItems.any((lineItem) => lineItem.aiSuggested),
        createdBy: existingExpense.createdBy,
        createdAt: existingExpense.createdAt,
      );

      await ref.read(updateGroupExpenseProvider)(
        expense: updatedExpense,
        allocations: allocations,
        items: items,
      );
    });

    if (!state.hasError) {
      final reference = (
        groupId: existingExpense.groupId,
        expenseId: existingExpense.id,
      );

      ref.invalidate(groupExpenseProvider(reference));
      ref.invalidate(groupExpenseItemsProvider(reference));
      ref.invalidate(groupExpenseAllocationsProvider(reference));
      ref.invalidate(groupExpensesProvider(existingExpense.groupId));
    }

    return !state.hasError;
  }

  Future<bool> deleteExpense({required GroupExpense expense}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final authenticatedUser = ref.read(authenticationStateProvider).value;

      if (authenticatedUser == null) {
        throw StateError('The user must be signed in.');
      }

      if (authenticatedUser.uid != expense.payerId) {
        throw StateError('Only the expense payer can delete this expense.');
      }

      if (expense.settlementStatus != GroupExpenseSettlementStatus.unsettled) {
        throw StateError(
          'An expense with recorded payments cannot be deleted.',
        );
      }

      await ref.read(deleteGroupExpenseProvider)(
        groupId: expense.groupId,
        expenseId: expense.id,
      );
    });

    if (!state.hasError) {
      final reference = (groupId: expense.groupId, expenseId: expense.id);

      ref.invalidate(groupExpenseProvider(reference));
      ref.invalidate(groupExpenseItemsProvider(reference));
      ref.invalidate(groupExpenseAllocationsProvider(reference));
      ref.invalidate(groupExpensesProvider(expense.groupId));
    }

    return !state.hasError;
  }

  Future<bool> recordSettlement({
    required String groupId,
    required String expenseId,
    required String payerId,
    required String participantId,
    required int amountMinor,
    required String currency,
    required PaymentMethod paymentMethod,
    required DateTime paidAt,
    String? note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final authenticatedUser = ref.read(authenticationStateProvider).value;

      if (authenticatedUser == null) {
        throw StateError('The user must be signed in.');
      }

      if (authenticatedUser.uid != payerId) {
        throw StateError('Only the expense payer can record the payment.');
      }

      final trimmedNote = note?.trim();

      final settlement = GroupExpenseSettlement(
        id: const Uuid().v4(),
        groupId: groupId,
        expenseId: expenseId,
        payerId: payerId,
        participantId: participantId,
        amountMinor: amountMinor,
        currency: currency,
        paymentMethod: paymentMethod,
        paidAt: paidAt,
        recordedBy: authenticatedUser.uid,
        note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      );

      await ref.read(recordGroupExpenseSettlementProvider)(
        settlement: settlement,
      );

      try {
        await ref
            .read(groupNotificationDataSourceProvider)
            .notifySettlementCreated(
              groupId: groupId,
              expenseId: expenseId,
              settlementId: settlement.id,
            );
      } catch (error) {
        debugPrint('Group settlement notification error: $error');
      }
    });

    if (!state.hasError) {
      final reference = (groupId: groupId, expenseId: expenseId);

      ref.invalidate(groupExpenseProvider(reference));
      ref.invalidate(groupExpenseAllocationsProvider(reference));
      ref.invalidate(groupExpensesProvider(groupId));
    }

    return !state.hasError;
  }

  void clearState() {
    state = const AsyncData(null);
  }
}
