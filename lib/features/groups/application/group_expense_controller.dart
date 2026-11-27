import 'dart:async';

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
    required String payerId,
    required List<String> participantIds,
    GroupExpenseSplitMethod splitMethod = GroupExpenseSplitMethod.equal,
    Map<String, int> unequalSubtotalShares = const {},
    Map<int, List<String>> lineItemParticipantIds = const {},
    required int subtotalMinor,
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

      if (payerId.isEmpty) {
        throw ArgumentError('The payer is required.');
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

      if (taxMinor < 0 || serviceChargeMinor < 0) {
        throw ArgumentError('Tax and service charge cannot be negative.');
      }

      final totalMinor = subtotalMinor + taxMinor + serviceChargeMinor;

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
        participantIds: uniqueParticipantIds,
        splitMethod: splitMethod,
        subtotalMinor: subtotalMinor,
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
    });

    if (!state.hasError) {
      ref.invalidate(groupExpensesProvider(groupId));
    }

    return !state.hasError;
  }

  void clearState() {
    state = const AsyncData(null);
  }
}
