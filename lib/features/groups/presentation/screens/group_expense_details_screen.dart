// This screen shows expense details, item assignments and participant payments.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/widgets/app_detail_row.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../../personal_transactions/presentation/extensions/personal_transaction_display_extensions.dart';
import '../../../receipt_processing/presentation/widgets/receipt_breakdown_card.dart';
import '../../application/group_expense_providers.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../../domain/entities/group_member.dart';
import '../../domain/entities/group_guest.dart';
import '../../../authentication/application/authentication_providers.dart';
import '../widgets/record_group_expense_settlement_dialog.dart';
import '../../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../application/group_expense_controller.dart';
import 'group_expense_form_screen.dart';

class GroupExpenseDetailsArguments {
  const GroupExpenseDetailsArguments({
    required this.group,
    required this.expenseId,
  });

  final ExpenseGroup group;
  final String expenseId;
}

class GroupExpenseDetailsScreen extends ConsumerWidget {
  const GroupExpenseDetailsScreen({
    required this.group,
    required this.expenseId,
    super.key,
  });

  final ExpenseGroup group;
  final String expenseId;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _memberName(List<GroupMember> members, String userId) {
    for (final member in members) {
      if (member.userId == userId) {
        return member.displayNameSnapshot;
      }
    }

    return 'Group member';
  }

  String _participantName(
    List<GroupMember> members,
    List<GroupGuest> guests,
    String participantId,
  ) {
    for (final member in members) {
      if (member.userId == participantId) {
        return member.displayNameSnapshot;
      }
    }

    for (final guest in guests) {
      if (guest.guestId != participantId) {
        continue;
      }

      final linkedUserId = guest.linkedUserId;

      if (linkedUserId != null) {
        for (final member in members) {
          if (member.userId == linkedUserId) {
            return '${member.displayNameSnapshot} (Linked guest)';
          }
        }
      }

      return '${guest.displayName} (Guest)';
    }

    return 'Group participant';
  }

  String _splitMethodLabel(GroupExpenseSplitMethod splitMethod) {
    return switch (splitMethod) {
      GroupExpenseSplitMethod.equal => 'Equal split',
      GroupExpenseSplitMethod.unequal => 'Unequal split',
      GroupExpenseSplitMethod.lineItem => 'Line item split',
    };
  }

  void _retryAll(WidgetRef ref, GroupExpenseReference reference) {
    ref.invalidate(groupExpenseProvider(reference));
    ref.invalidate(groupExpenseItemsProvider(reference));
    ref.invalidate(groupExpenseAllocationsProvider(reference));
  }

  Future<void> _editExpense(
    BuildContext context,
    WidgetRef ref,
    GroupExpense expense,
    List<GroupExpenseItem> items,
    List<GroupExpenseAllocation> allocations,
  ) async {
    final updated = await context.push<bool>(
      AppRoutes.addGroupExpense,
      extra: GroupExpenseFormArguments(
        group: group,
        expense: expense,
        items: items,
        allocations: allocations,
      ),
    );

    if (updated != true || !context.mounted) {
      return;
    }

    final reference = (groupId: group.id, expenseId: expense.id);

    _retryAll(ref, reference);
  }

  Future<void> _deleteExpense(
    BuildContext context,
    WidgetRef ref,
    GroupExpense expense,
  ) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Delete group expense?',
      message:
          'This group expense, its item details, and participant shares will be permanently removed.',
      cancelLabel: 'Keep expense',
      confirmLabel: 'Delete expense',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final succeeded = await ref
        .read(groupExpenseControllerProvider.notifier)
        .deleteExpense(expense: expense);

    if (!context.mounted) {
      return;
    }

    if (succeeded) {
      final messenger = ScaffoldMessenger.of(context);

      context.pop();

      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Group expense deleted successfully.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 17),
          ),
        ),
      );

      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to delete the group expense. Please try again.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 17),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reference = (groupId: group.id, expenseId: expenseId);

    final currentUserId = ref.watch(authenticationStateProvider).value?.uid;

    final controllerState = ref.watch(groupExpenseControllerProvider);

    final isProcessing = controllerState.isLoading;
    final expenseValue = ref.watch(groupExpenseProvider(reference));
    final itemsValue = ref.watch(groupExpenseItemsProvider(reference));
    final allocationsValue = ref.watch(
      groupExpenseAllocationsProvider(reference),
    );

    final members =
        ref.watch(groupMembersProvider(group.id)).value ??
        const <GroupMember>[];

    final guests =
        ref.watch(groupGuestsProvider(group.id)).value ?? const <GroupGuest>[];

    return AppPageScaffold(
      title: 'Expense details',
      onBack: () => context.pop(),
      child: expenseValue.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: AppColours.signInYellow,
            strokeWidth: 3,
          ),
        ),
        error: (error, stackTrace) {
          debugPrint('Group expense details error: $error');
          debugPrintStack(
            label: 'Group expense details stack trace',
            stackTrace: stackTrace,
          );

          return _PageError(onRetry: () => _retryAll(ref, reference));
        },
        data: (expense) {
          if (expense == null) {
            return const _MissingExpense();
          }

          final canManageExpense =
              currentUserId == expense.payerId &&
              expense.settlementStatus ==
                  GroupExpenseSettlementStatus.unsettled;

          final loadedItems = itemsValue.value;
          final loadedAllocations = allocationsValue.value;

          final canEditExpense =
              canManageExpense &&
              loadedItems != null &&
              loadedAllocations != null;

          final payerName = _memberName(members, expense.payerId);

          return ListView(
            padding: const EdgeInsets.fromLTRB(33, 30, 20, 40),
            children: [
              _ExpenseSummaryCard(expense: expense),
              const SizedBox(height: 14),
              _ExpenseInformationCard(
                groupName: group.name,
                payerName: payerName,
                expense: expense,
                formattedDate: _formatDate(expense.occurredAt),
                splitMethodLabel: _splitMethodLabel(expense.splitMethod),
              ),
              const SizedBox(height: 14),
              itemsValue.when(
                loading: () =>
                    const _LoadingCard(message: 'Loading expense breakdown...'),
                error: (error, stackTrace) {
                  debugPrint('Group expense items error: $error');

                  return _SectionErrorCard(
                    message: 'Unable to load the expense breakdown.',
                    onRetry: () {
                      ref.invalidate(groupExpenseItemsProvider(reference));
                    },
                  );
                },
                data: (items) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ReceiptBreakdownCard(
                        title: 'Expense breakdown',
                        merchantName: expense.title,
                        items: items
                            .map(
                              (item) => ReceiptBreakdownItem(
                                name: item.name,
                                quantity: item.quantity,
                                unitAmountMinor: item.unitAmountMinor,
                                subtotalMinor: item.subtotalMinor,
                                categoryName:
                                    PredefinedTransactionCategories.nameFor(
                                      item.categoryId,
                                    ),
                              ),
                            )
                            .toList(growable: false),
                        subtotalMinor: expense.subtotalMinor,
                        discountMinor: expense.discountMinor,
                        taxMinor: expense.taxMinor,
                        serviceChargeMinor: expense.serviceChargeMinor,
                      ),
                      if (expense.splitMethod ==
                          GroupExpenseSplitMethod.lineItem) ...[
                        const SizedBox(height: 14),
                        _ItemAssignmentsCard(
                          items: items,
                          participantName: (participantId) {
                            return _participantName(
                              members,
                              guests,
                              participantId,
                            );
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              allocationsValue.when(
                loading: () => const _LoadingCard(
                  message: 'Loading participant shares...',
                ),
                error: (error, stackTrace) {
                  debugPrint('Group expense allocations error: $error');

                  return _SectionErrorCard(
                    message: 'Unable to load the member shares.',
                    onRetry: () {
                      ref.invalidate(
                        groupExpenseAllocationsProvider(reference),
                      );
                    },
                  );
                },
                data: (allocations) {
                  return _MemberSharesCard(
                    allocations: allocations,
                    currency: expense.currency,
                    memberName: (participantId) {
                      return _participantName(members, guests, participantId);
                    },
                    canRecordPayments: currentUserId == expense.payerId,
                    onRecordPayment: (allocation, participantName) async {
                      final recorded = await showDialog<bool>(
                        context: context,
                        builder: (context) {
                          return RecordGroupExpenseSettlementDialog(
                            expense: expense,
                            allocation: allocation,
                            participantName: participantName,
                          );
                        },
                      );

                      if (recorded == true && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Payment recorded successfully.',
                              style: TextStyle(
                                fontFamily: 'Farsan',
                                fontSize: 17,
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
              if (canManageExpense) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: isProcessing || !canEditExpense
                      ? null
                      : () {
                          _editExpense(
                            context,
                            ref,
                            expense,
                            loadedItems,
                            loadedAllocations,
                          );
                        },
                  style: AppStyles.primaryActionButton,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit group expense'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () {
                          _deleteExpense(context, ref, expense);
                        },
                  style: AppStyles.destructiveActionButton,
                  icon: isProcessing
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            color: AppColours.deleteRed,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.delete_outline_rounded, size: 17),
                  label: Text(
                    isProcessing ? 'Deleting...' : 'Delete group expense',
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ExpenseSummaryCard extends StatelessWidget {
  const _ExpenseSummaryCard({required this.expense});

  final GroupExpense expense;

  String get _statusLabel {
    return switch (expense.settlementStatus) {
      GroupExpenseSettlementStatus.unsettled => 'Unsettled',
      GroupExpenseSettlementStatus.partiallySettled => 'Partly settled',
      GroupExpenseSettlementStatus.settled => 'Settled',
    };
  }

  Color get _statusColour {
    return switch (expense.settlementStatus) {
      GroupExpenseSettlementStatus.unsettled => AppColours.deleteRed,
      GroupExpenseSettlementStatus.partiallySettled => AppColours.chartAmber,
      GroupExpenseSettlementStatus.settled => AppColours.activeGreen,
    };
  }

  @override
  Widget build(BuildContext context) {
    final formattedTotal = Money(
      minorUnits: expense.totalMinor,
      currency: expense.currency,
    ).formatted;

    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            color: AppColours.ink,
            size: 28,
          ),
          const SizedBox(height: 7),
          Text(
            expense.title,
            textAlign: TextAlign.center,
            softWrap: true,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 25,
              height: 1,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 7),
          ResponsiveAmountText(
            amount: formattedTotal,
            maximumWidth: 280,
            alignment: Alignment.center,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 25,
              fontWeight: FontWeight.w600,
              height: 1,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppColours.white,
              border: Border.all(color: _statusColour, width: 1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _statusLabel,
              style: TextStyle(
                fontFamily: 'Farsan',
                color: _statusColour,
                fontSize: 17,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseInformationCard extends StatelessWidget {
  const _ExpenseInformationCard({
    required this.groupName,
    required this.payerName,
    required this.expense,
    required this.formattedDate,
    required this.splitMethodLabel,
  });

  final String groupName;
  final String payerName;
  final GroupExpense expense;
  final String formattedDate;
  final String splitMethodLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          AppDetailRow(
            icon: Icons.groups_outlined,
            label: 'Group',
            value: groupName,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: PredefinedTransactionCategories.nameFor(expense.categoryId),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.person_outline,
            label: 'Paid by',
            value: payerName,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.payments_outlined,
            label: 'Payment method',
            value: expense.paymentMethod.label,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Expense date',
            value: formattedDate,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.call_split_rounded,
            label: 'Split method',
            value: splitMethodLabel,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.people_outline_rounded,
            label: 'Participants',
            value:
                '${expense.participantIds.length} participant'
                '${expense.participantIds.length == 1 ? '' : 's'}',
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: expense.aiAssisted
                ? Icons.auto_awesome_outlined
                : Icons.edit_note_outlined,
            label: 'Entry method',
            value: expense.aiAssisted ? 'Receipt assisted' : 'Manual entry',
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.notes_outlined,
            label: 'Notes',
            value: expense.note?.trim().isNotEmpty == true
                ? expense.note!.trim()
                : 'No notes',
          ),
        ],
      ),
    );
  }
}

class _ItemAssignmentsCard extends StatefulWidget {
  const _ItemAssignmentsCard({
    required this.items,
    required this.participantName,
  });

  final List<GroupExpenseItem> items;
  final String Function(String participantId) participantName;

  @override
  State<_ItemAssignmentsCard> createState() => _ItemAssignmentsCardState();
}

class _ItemAssignmentsCardState extends State<_ItemAssignmentsCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColours.paleYellow,
              borderRadius: _isExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(18))
                  : BorderRadius.circular(18),
            ),
            child: InkWell(
              borderRadius: _isExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(18))
                  : BorderRadius.circular(18),
              onTap: () {
                setState(() {
                  _isExpanded = !_isExpanded;
                });
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 11),
                child: Row(
                  children: [
                    const Icon(
                      Icons.assignment_ind_outlined,
                      color: AppColours.ink,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Item assignments',
                        style: TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 20,
                          height: 1,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColours.ink,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isExpanded) ...[
            const Divider(height: 1, thickness: 1, color: AppColours.ink),

            if (widget.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No item assignments are available.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 17,
                  ),
                ),
              )
            else
              for (var index = 0; index < widget.items.length; index++) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColours.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColours.ink, width: 1),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.items[index].name,
                              style: const TextStyle(
                                fontFamily: 'Farsan',
                                color: AppColours.ink,
                                fontSize: 18,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 7),
                            if (widget.items[index].participantIds.isEmpty)
                              const Text(
                                'No participants assigned',
                                style: TextStyle(
                                  fontFamily: 'Farsan',
                                  color: AppColours.mutedText,
                                  fontSize: 16,
                                ),
                              )
                            else
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: widget.items[index].participantIds
                                    .map(
                                      (participantId) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColours.signInYellow,
                                          border: Border.all(
                                            color: AppColours.ink,
                                            width: 1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.person_outline,
                                              color: AppColours.ink,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              widget.participantName(
                                                participantId,
                                              ),
                                              style: const TextStyle(
                                                fontFamily: 'Farsan',
                                                color: AppColours.ink,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(growable: false),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (index != widget.items.length - 1)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColours.progressTrack,
                  ),
              ],
          ],
        ],
      ),
    );
  }
}

class _MemberSharesCard extends StatelessWidget {
  const _MemberSharesCard({
    required this.allocations,
    required this.currency,
    required this.memberName,
    required this.canRecordPayments,
    required this.onRecordPayment,
  });

  final List<GroupExpenseAllocation> allocations;
  final String currency;
  final String Function(String userId) memberName;
  final bool canRecordPayments;
  final void Function(GroupExpenseAllocation allocation, String participantName)
  onRecordPayment;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 11),
            child: const Row(
              children: [
                Icon(
                  Icons.people_alt_outlined,
                  color: AppColours.ink,
                  size: 18,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Participant shares',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 20,
                      height: 1,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColours.ink),
          if (allocations.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 18),
              child: Text(
                'No participant shares are available.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 17,
                ),
              ),
            )
          else
            for (var index = 0; index < allocations.length; index++) ...[
              if (index > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColours.progressTrack,
                ),
              _AllocationRow(
                allocation: allocations[index],
                currency: currency,
                memberName: memberName(allocations[index].userId),
                onRecordPayment:
                    canRecordPayments && allocations[index].outstandingMinor > 0
                    ? () {
                        onRecordPayment(
                          allocations[index],
                          memberName(allocations[index].userId),
                        );
                      }
                    : null,
              ),
            ],
        ],
      ),
    );
  }
}

class _AllocationRow extends StatelessWidget {
  const _AllocationRow({
    required this.allocation,
    required this.currency,
    required this.memberName,
    required this.onRecordPayment,
  });

  final GroupExpenseAllocation allocation;
  final String currency;
  final String memberName;
  final VoidCallback? onRecordPayment;

  String get _statusLabel {
    return switch (allocation.status) {
      GroupAllocationStatus.unpaid => 'Unpaid',
      GroupAllocationStatus.partiallyPaid => 'Partly paid',
      GroupAllocationStatus.settled => 'Settled',
    };
  }

  Color get _statusColour {
    return switch (allocation.status) {
      GroupAllocationStatus.unpaid => AppColours.deleteRed,
      GroupAllocationStatus.partiallyPaid => AppColours.chartAmber,
      GroupAllocationStatus.settled => AppColours.activeGreen,
    };
  }

  @override
  Widget build(BuildContext context) {
    final share = Money(
      minorUnits: allocation.shareMinor,
      currency: currency,
    ).formatted;

    final paid = Money(
      minorUnits: allocation.settledMinor,
      currency: currency,
    ).formatted;

    final outstanding = Money(
      minorUnits: allocation.outstandingMinor,
      currency: currency,
    ).formatted;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline,
              color: AppColours.ink,
              size: 18,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  memberName,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 19,
                    height: 1,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Paid: $paid',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 15,
                  ),
                ),
                Text(
                  'Outstanding: $outstanding',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 15,
                  ),
                ),
                if (onRecordPayment != null) ...[
                  const SizedBox(height: 9),
                  FilledButton.icon(
                    onPressed: onRecordPayment,
                    style: FilledButton.styleFrom(
                      foregroundColor: AppColours.ink,
                      backgroundColor: AppColours.healthyGreen,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      side: const BorderSide(color: AppColours.ink, width: 1),
                      shape: const StadiumBorder(),
                      elevation: 2,
                      shadowColor: const Color(0x40000000),
                    ),
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: const Text(
                      'Record payment',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        fontSize: 16,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ResponsiveAmountText(
                amount: share,
                maximumWidth: 105,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 18,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColours.white,
                  border: Border.all(color: _statusColour),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: _statusColour,
                    fontSize: 14,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              color: AppColours.signInYellow,
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.mutedText,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionErrorCard extends StatelessWidget {
  const _SectionErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColours.deleteRed,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 13),
          OutlinedButton.icon(
            onPressed: onRetry,
            style: AppStyles.neutralActionButton,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _PageError extends StatelessWidget {
  const _PageError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 70, 24, 40),
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: AppColours.deleteRed,
          size: 38,
        ),
        const SizedBox(height: 10),
        const Text(
          'Unable to load the expense details.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.ink,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onRetry,
          style: AppStyles.neutralActionButton,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Try again'),
        ),
      ],
    );
  }
}

class _MissingExpense extends StatelessWidget {
  const _MissingExpense();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 70, 24, 40),
      children: const [
        Icon(
          Icons.receipt_long_outlined,
          color: AppColours.mutedText,
          size: 38,
        ),
        SizedBox(height: 10),
        Text(
          'This group expense is no longer available.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.mutedText,
            fontSize: 20,
          ),
        ),
      ],
    );
  }
}
