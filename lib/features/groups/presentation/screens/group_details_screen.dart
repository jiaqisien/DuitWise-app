// This screen displays group balances, members, guests and invitation controls.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../application/group_controller.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_member.dart';
import '../../domain/entities/group_enums.dart';
import '../../application/group_invitation_controller.dart';
import '../../domain/entities/created_group_invitation.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../authentication/application/authentication_providers.dart';
import '../../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../application/group_invitation_providers.dart';
import '../../domain/entities/group_invitation.dart';
import '../../domain/entities/group_guest.dart';
import 'group_expenses_screen.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../application/group_balance_providers.dart';
import '../../domain/entities/group_participant_balance.dart';
import 'group_expense_details_screen.dart';

enum _GroupMenuAction { archive }

class GroupDetailsScreen extends ConsumerWidget {
  const GroupDetailsScreen({required this.group, super.key});

  final ExpenseGroup group;

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Not available';
    }

    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${monthNames[date.month - 1]} ${date.year}';
  }

  Future<void> _showInvitationDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    ref.read(groupInvitationControllerProvider.notifier).clearState();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _CreateInvitationDialog(groupId: group.id);
      },
    );
  }

  Future<void> _showGuestDialog(BuildContext context, WidgetRef ref) async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _CreateGuestDialog(groupId: group.id);
      },
    );

    if (created != true || !context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Guest participant added successfully.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  Future<void> _archiveGroup(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Archive this group?',
      message:
          'The group will be removed from your active group list. All outstanding balances must be settled before the group can be archived.',
      cancelLabel: 'Keep group',
      confirmLabel: 'Archive group',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final archived = await ref
        .read(groupControllerProvider.notifier)
        .archiveGroup(group: group);

    if (!context.mounted) {
      return;
    }

    if (archived) {
      router.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'The group was archived successfully.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );
      return;
    }

    final error = ref.read(groupControllerProvider).error;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error is StateError
              ? error.message
              : 'The group could not be archived. Settle all outstanding balances and try again.',
          style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(authenticationStateProvider).value?.uid;
    final isGroupOwner = currentUserId == group.ownerId;
    final groupOperationState = ref.watch(groupControllerProvider);

    return AppPageScaffold(
      title: 'Group details',
      onBack: () => context.pop(),
      headerTrailing: isGroupOwner && group.status == GroupStatus.active
          ? PopupMenuButton<_GroupMenuAction>(
              tooltip: 'Group actions',
              enabled: !groupOperationState.isLoading,
              color: AppColours.white,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppColours.ink, width: 1),
                borderRadius: BorderRadius.circular(12),
              ),
              icon: groupOperationState.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColours.ink,
                      ),
                    )
                  : const Icon(
                      Icons.more_vert_rounded,
                      color: AppColours.ink,
                      size: 23,
                    ),
              onSelected: (action) {
                if (action == _GroupMenuAction.archive) {
                  _archiveGroup(context, ref);
                }
              },
              itemBuilder: (context) {
                return const [
                  PopupMenuItem<_GroupMenuAction>(
                    value: _GroupMenuAction.archive,
                    child: Row(
                      children: [
                        Icon(
                          Icons.archive_outlined,
                          color: AppColours.deleteRed,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Archive group',
                          style: TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.deleteRed,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },
            )
          : null,
      child: DefaultTabController(
        length: 3,
        initialIndex: 0,
        child: Column(
          children: [
            _EntranceAnimation(
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColours.ink, width: 1),
                  ),
                ),
                child: TabBar(
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelPadding: EdgeInsets.zero,
                  dividerColor: Colors.transparent,
                  labelColor: AppColours.ink,
                  unselectedLabelColor: AppColours.mutedText,
                  overlayColor: WidgetStatePropertyAll(
                    AppColours.signInYellow.withValues(alpha: 0.12),
                  ),
                  indicator: const BoxDecoration(
                    color: AppColours.signInYellow,
                  ),
                  labelStyle: const TextStyle(
                    fontFamily: 'Farsan',
                    fontSize: 17,
                    letterSpacing: 0.5,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'Farsan',
                    fontSize: 17,
                    letterSpacing: 0.5,
                  ),
                  tabs: const [
                    _SegmentTab(text: 'Members'),
                    _SegmentTab(text: 'Expenses', showLeftDivider: true),
                    _SegmentTab(text: 'Balances', showLeftDivider: true),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(33, 20, 20, 24),
                          children: [
                            _GroupInformationCard(
                              group: group,
                              formattedCreatedDate: _formatDate(
                                group.createdAt,
                              ),
                            ),
                            const SizedBox(height: 15),
                            _GroupMembersCard(groupId: group.id),
                            const SizedBox(height: 15),
                            _GroupGuestsCard(
                              groupId: group.id,
                              isGroupOwner: isGroupOwner,
                            ),
                            if (isGroupOwner) ...[
                              const SizedBox(height: 15),
                              _ActiveInvitationsCard(groupId: group.id),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        decoration: const BoxDecoration(
                          color: AppColours.background,
                          border: Border(
                            top: BorderSide(
                              color: AppColours.progressTrack,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _showGuestDialog(context, ref);
                                },
                                style: AppStyles.successActionButton,
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add Guest'),
                              ),
                            ),
                            if (isGroupOwner) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    _showInvitationDialog(context, ref);
                                  },
                                  style: AppStyles.primaryActionButton,
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Invite Member'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  _GroupExpensesCard(group: group),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(33, 20, 20, 24),
                    children: [
                      _GroupBalanceSummaryCard(
                        group: group,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntranceAnimation extends StatelessWidget {
  const _EntranceAnimation({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: animatedChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _GroupInformationCard extends StatelessWidget {
  const _GroupInformationCard({
    required this.group,
    required this.formattedCreatedDate,
  });

  final ExpenseGroup group;
  final String formattedCreatedDate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: Image.asset(
              'assets/images/group_detail_icon.png',
              width: 70,
              height: 70,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 27,
                    height: 1,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Created on $formattedCreatedDate',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 17,
                    height: 1,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({required this.text, this.showLeftDivider = false});

  final String text;
  final bool showLeftDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: showLeftDivider
          ? const BoxDecoration(
              border: Border(left: BorderSide(color: AppColours.ink, width: 1)),
            )
          : null,
      child: Text(text),
    );
  }
}

class _GroupExpensesCard extends StatelessWidget {
  const _GroupExpensesCard({required this.group});

  final ExpenseGroup group;

  @override
  Widget build(BuildContext context) {
    return GroupExpensesScreen(group: group, embedded: true);
  }
}

class _GroupBalanceSummaryCard extends ConsumerWidget {
  const _GroupBalanceSummaryCard({
    required this.group,
  });

  final ExpenseGroup group;

  String get groupId => group.id;

  String get currency => group.defaultCurrency;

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
      if (guest.guestId == participantId) {
        return '${guest.displayName} (Guest)';
      }
    }

    return 'Group participant';
  }

  Future<void> _showBalanceDetails({
    required BuildContext context,
    required GroupParticipantBalance balance,
    required String participantName,
    required List<GroupMember> members,
    required List<GroupGuest> guests,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _GroupBalanceDetailsSheet(
          group: group,
          balance: balance,
          participantName: participantName,
          members: members,
          guests: guests,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balanceValue = ref.watch(groupBalanceSummaryProvider(groupId));

    final members =
        ref.watch(groupMembersProvider(groupId)).value ?? const <GroupMember>[];

    final guests =
        ref.watch(groupGuestsProvider(groupId)).value ?? const <GroupGuest>[];

    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 11),
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColours.ink,
                  size: 18,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Outstanding balances',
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
          balanceValue.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(
                color: AppColours.signInYellow,
                strokeWidth: 2,
              ),
            ),
            error: (error, stackTrace) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                child: Column(
                  children: [
                    const Text(
                      'Unable to calculate group balances.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.deleteRed,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(groupBalanceSummaryProvider(groupId));
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            },
            data: (balances) {
              if (balances.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 18),
                  child: Text(
                    'All group balances are settled~',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.mutedText,
                      fontSize: 17,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (var index = 0; index < balances.length; index++) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColours.progressTrack,
                      ),
                    _GroupBalanceRow(
                      balance: balances[index],
                      currency: currency,
                      participantName: _participantName(
                        members,
                        guests,
                        balances[index].participantId,
                      ),
                      onViewDetails: () {
                        _showBalanceDetails(
                          context: context,
                          balance: balances[index],
                          participantName: _participantName(
                            members,
                            guests,
                            balances[index].participantId,
                          ),
                          members: members,
                          guests: guests,
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GroupBalanceRow extends StatelessWidget {
  const _GroupBalanceRow({
    required this.balance,
    required this.currency,
    required this.participantName,
    required this.onViewDetails,
  });

  final GroupParticipantBalance balance;
  final String currency;
  final String participantName;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final amountOwed = Money(
      minorUnits: balance.owesMinor,
      currency: currency,
    ).formatted;

    final amountReceivable = Money(
      minorUnits: balance.receivableMinor,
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
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            child: Text(
              participantName.isEmpty ? '?' : participantName[0].toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participantName,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 20,
                  ),
                ),
                if (balance.owesMinor > 0) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Owes: $amountOwed',
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.deleteRed,
                      fontSize: 17,
                    ),
                  ),
                ],
                if (balance.receivableMinor > 0) ...[
                  const SizedBox(height: 3),
                  Text(
                    'To receive: $amountReceivable',
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.activeGreen,
                      fontSize: 17,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: OutlinedButton.icon(
              onPressed: onViewDetails,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColours.ink,
                backgroundColor: AppColours.signInYellow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: const BorderSide(color: AppColours.ink, width: 1),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.receipt_long_outlined, size: 15),
              label: const Text(
                'Details',
                style: TextStyle(
                  fontFamily: 'Farsan',
                  fontSize: 15,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupBalanceDetailsSheet extends ConsumerWidget {
  const _GroupBalanceDetailsSheet({
    required this.group,
    required this.balance,
    required this.participantName,
    required this.members,
    required this.guests,
  });

  final ExpenseGroup group;
  final GroupParticipantBalance balance;
  final String participantName;
  final List<GroupMember> members;
  final List<GroupGuest> guests;

  String _participantName(String participantId) {
    for (final member in members) {
      if (member.userId == participantId) {
        return member.displayNameSnapshot;
      }
    }

    for (final guest in guests) {
      if (guest.guestId == participantId) {
        return '${guest.displayName} (Guest)';
      }
    }

    return 'Group participant';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reference = (
      groupId: group.id,
      participantId: balance.participantId,
    );

    final breakdownValue = ref.watch(groupBalanceBreakdownProvider(reference));

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColours.background,
            border: Border(
              top: BorderSide(color: AppColours.ink, width: 1),
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColours.progressTrack,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Balance details',
                            style: TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 25,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            participantName,
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.mutedText,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: AppColours.ink),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColours.ink),
              Expanded(
                child: breakdownValue.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColours.signInYellow,
                      strokeWidth: 2,
                    ),
                  ),
                  error: (error, stackTrace) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Unable to load the balance details.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Farsan',
                                color: AppColours.deleteRed,
                                fontSize: 19,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () {
                                ref.invalidate(
                                  groupBalanceBreakdownProvider(reference),
                                );
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  data: (items) {
                    if (items.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No outstanding expense details found.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.mutedText,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];

                        return _BalanceBreakdownTile(
                          item: item,
                          currency: group.defaultCurrency,
                          counterpartyName: _participantName(
                            item.counterpartyId,
                          ),
                          onOpenExpense: () {
                            final router = GoRouter.of(context);
                            Navigator.of(context).pop();
                            router.push(
                              AppRoutes.groupExpenseDetails,
                              extra: GroupExpenseDetailsArguments(
                                group: group,
                                expenseId: item.expense.id,
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceBreakdownTile extends StatelessWidget {
  const _BalanceBreakdownTile({
    required this.item,
    required this.currency,
    required this.counterpartyName,
    required this.onOpenExpense,
  });

  final GroupBalanceBreakdownItem item;
  final String currency;
  final String counterpartyName;
  final VoidCallback onOpenExpense;

  @override
  Widget build(BuildContext context) {
    final isOwed = item.type == GroupBalanceBreakdownType.owes;

    final outstanding = Money(
      minorUnits: item.allocation.outstandingMinor,
      currency: currency,
    ).formatted;

    final relationship = isOwed
        ? 'Owes $counterpartyName'
        : 'To receive from $counterpartyName';

    final relationshipColour = isOwed
        ? AppColours.deleteRed
        : AppColours.activeGreen;

    final relationshipIcon = isOwed ? Icons.north_east : Icons.south_west;

    final expenseDate = MaterialLocalizations.of(
      context,
    ).formatMediumDate(item.expense.occurredAt);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenExpense,
        borderRadius: BorderRadius.circular(AppStyles.cardRadius),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            color: AppColours.white,
            border: Border.all(color: AppColours.ink, width: 1),
            borderRadius: BorderRadius.circular(AppStyles.cardRadius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.expense.title,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 19,
                        height: 1,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      expenseDate,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.mutedText,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Icon(
                          relationshipIcon,
                          color: relationshipColour,
                          size: 17,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            relationship,
                            style: TextStyle(
                              fontFamily: 'Farsan',
                              color: relationshipColour,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Remaining',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.mutedText,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ResponsiveAmountText(
                    amount: outstanding,
                    maximumWidth: 105,
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: relationshipColour,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.chevron_right,
                color: AppColours.ink,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollapsibleParticipantSection extends StatefulWidget {
  const _CollapsibleParticipantSection({
    required this.icon,
    required this.title,
    required this.count,
    required this.child,
  });

  final IconData icon;
  final String title;
  final int count;
  final Widget child;

  @override
  State<_CollapsibleParticipantSection> createState() =>
      _CollapsibleParticipantSectionState();
}

class _CollapsibleParticipantSectionState
    extends State<_CollapsibleParticipantSection> {
  var _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final headerRadius = _isExpanded
        ? const BorderRadius.vertical(top: Radius.circular(18))
        : BorderRadius.circular(18);

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: headerRadius,
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Container(
              decoration: BoxDecoration(
                color: AppColours.paleYellow,
                borderRadius: headerRadius,
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 11),
              child: Row(
                children: [
                  Icon(widget.icon, color: AppColours.ink, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 20,
                        height: 1,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 28),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColours.white,
                      border: Border.all(color: AppColours.ink, width: 1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.count.toString(),
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 15,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColours.ink,
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_isExpanded) ...[
          const Divider(height: 1, thickness: 1, color: AppColours.ink),
          widget.child,
        ],
      ],
    );
  }
}

class _GroupMembersCard extends ConsumerWidget {
  const _GroupMembersCard({required this.groupId});
  final String groupId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(authenticationStateProvider).value?.uid;
    final membersValue = ref.watch(groupMembersProvider(groupId));
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: membersValue.when(
        loading: () => const SizedBox(
          height: 125,
          child: Center(
            child: CircularProgressIndicator(
              color: AppColours.signInYellow,
              strokeWidth: 3,
            ),
          ),
        ),
        error: (error, stackTrace) {
          debugPrint('Group members error: $error');
          debugPrintStack(
            label: 'Group members stack trace',
            stackTrace: stackTrace,
          );
          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColours.deleteRed,
                  size: 34,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Unable to load group members.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 13),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.invalidate(groupMembersProvider(groupId));
                  },
                  style: AppStyles.neutralActionButton,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Try again'),
                ),
              ],
            ),
          );
        },
        data: (members) {
          return _CollapsibleParticipantSection(
            icon: Icons.group_outlined,
            title: 'Group members',
            count: members.length,
            child: members.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(22),
                    child: Text(
                      'No active members found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.mutedText,
                        fontSize: 18,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var index = 0; index < members.length; index++) ...[
                        _GroupMemberRow(
                          member: members[index],
                          isCurrentUser: members[index].userId == currentUserId,
                        ),
                        if (index != members.length - 1)
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColours.progressTrack,
                          ),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _GroupGuestsCard extends ConsumerWidget {
  const _GroupGuestsCard({required this.groupId, required this.isGroupOwner});

  final String groupId;
  final bool isGroupOwner;

  Future<void> _showLinkDialog(
    BuildContext context,
    WidgetRef ref,
    GroupGuest guest,
    List<GroupMember> availableMembers,
  ) async {
    final linked = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _LinkGuestDialog(
          groupId: groupId,
          guest: guest,
          members: availableMembers,
        );
      },
    );

    if (linked != true || !context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Guest linked to the registered member.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guestsValue = ref.watch(groupGuestsProvider(groupId));

    final members =
        ref.watch(groupMembersProvider(groupId)).value ?? const <GroupMember>[];

    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: guestsValue.when(
        loading: () => const SizedBox(
          height: 100,
          child: Center(
            child: CircularProgressIndicator(
              color: AppColours.signInYellow,
              strokeWidth: 3,
            ),
          ),
        ),
        error: (error, stackTrace) {
          debugPrint('Group guests error: $error');

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Unable to load guest participants.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.deleteRed,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.invalidate(groupGuestsProvider(groupId));
                  },
                  style: AppStyles.neutralActionButton,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Try again'),
                ),
              ],
            ),
          );
        },
        data: (guests) {
          final linkedUserIds = guests
              .map((guest) => guest.linkedUserId)
              .whereType<String>()
              .toSet();

          final availableMembers = members
              .where(
                (member) =>
                    member.status == GroupMemberStatus.active &&
                    member.role == GroupMemberRole.member &&
                    !linkedUserIds.contains(member.userId),
              )
              .toList();

          String? linkedMemberName(GroupGuest guest) {
            final linkedUserId = guest.linkedUserId;

            if (linkedUserId == null) {
              return null;
            }

            for (final member in members) {
              if (member.userId == linkedUserId) {
                return member.displayNameSnapshot;
              }
            }

            return 'Registered member';
          }

          return _CollapsibleParticipantSection(
            icon: Icons.person_outline_rounded,
            title: 'Guest participants',
            count: guests.length,
            child: guests.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(22),
                    child: Text(
                      'No temporary users added.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.mutedText,
                        fontSize: 18,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var index = 0; index < guests.length; index++) ...[
                        _GroupGuestRow(
                          guest: guests[index],
                          linkedMemberName: linkedMemberName(guests[index]),
                          onLink:
                              isGroupOwner &&
                                  guests[index].active &&
                                  availableMembers.isNotEmpty
                              ? () {
                                  _showLinkDialog(
                                    context,
                                    ref,
                                    guests[index],
                                    availableMembers,
                                  );
                                }
                              : null,
                        ),
                        if (index != guests.length - 1)
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColours.progressTrack,
                          ),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _GroupGuestRow extends StatelessWidget {
  const _GroupGuestRow({
    required this.guest,
    required this.linkedMemberName,
    required this.onLink,
  });

  final GroupGuest guest;
  final String? linkedMemberName;
  final VoidCallback? onLink;

  String get _initial {
    final name = guest.displayName.trim();

    if (name.isEmpty) {
      return '?';
    }

    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isLinked = guest.linkedUserId != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 12, 11),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              _initial,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 18,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guest.displayName,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 19,
                    height: 1.1,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isLinked
                      ? 'Linked to ${linkedMemberName ?? 'registered member'}'
                      : 'Not linked to an account',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          if (onLink != null)
            IconButton(
              tooltip: 'Link to member',
              visualDensity: VisualDensity.compact,
              onPressed: onLink,
              icon: const Icon(
                Icons.link_rounded,
                color: AppColours.ink,
                size: 21,
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(
              color: isLinked ? AppColours.signInYellow : AppColours.white,
              border: Border.all(color: AppColours.ink, width: 1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isLinked ? 'Linked' : 'Guest',
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 15,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkGuestDialog extends ConsumerStatefulWidget {
  const _LinkGuestDialog({
    required this.groupId,
    required this.guest,
    required this.members,
  });

  final String groupId;
  final GroupGuest guest;
  final List<GroupMember> members;

  @override
  ConsumerState<_LinkGuestDialog> createState() {
    return _LinkGuestDialogState();
  }
}

class _LinkGuestDialogState extends ConsumerState<_LinkGuestDialog> {
  String? _selectedUserId;
  bool _isSaving = false;
  String? _savingError;

  Future<void> _linkGuest() async {
    final selectedUserId = _selectedUserId;

    if (selectedUserId == null) {
      setState(() {
        _savingError = 'Select the registered member.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _savingError = null;
    });

    try {
      await ref
          .read(groupRepositoryProvider)
          .linkGroupGuest(
            groupId: widget.groupId,
            guestId: widget.guest.guestId,
            linkedUserId: selectedUserId,
          );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (error, stackTrace) {
      debugPrint('Link group guest error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
        _savingError = 'Unable to link the guest. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 340,
          maxHeight: screenHeight - bottomInset - 32,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Link guest',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 28,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () {
                            Navigator.of(context).pop();
                          },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColours.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Link ${widget.guest.displayName} to a registered member.',
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 18,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 24),
              AppFormFieldShadow(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedUserId,
                  isExpanded: true,
                  menuMaxHeight: 250,
                  decoration: AppStyles.formFieldDecoration(
                    labelText: 'Registered member',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                  ),
                  items: widget.members
                      .map(
                        (member) => DropdownMenuItem<String>(
                          value: member.userId,
                          child: Text(
                            member.displayNameSnapshot,
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              fontSize: 18,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          setState(() {
                            _selectedUserId = value;
                            _savingError = null;
                          });
                        },
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'This guest will no longer appear in new expenses. '
                'Previous expenses will remain linked to the member.',
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 16,
                  height: 1.2,
                ),
              ),
              if (_savingError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _savingError!,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.deleteRed,
                    fontSize: 17,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _linkGuest,
                style: AppStyles.primaryActionButton,
                icon: _isSaving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          color: AppColours.ink,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.link_rounded, size: 18),
                label: Text(_isSaving ? 'Linking...' : 'Link guest'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateGuestDialog extends ConsumerStatefulWidget {
  const _CreateGuestDialog({required this.groupId});

  final String groupId;

  @override
  ConsumerState<_CreateGuestDialog> createState() {
    return _CreateGuestDialogState();
  }
}

class _CreateGuestDialogState extends ConsumerState<_CreateGuestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  bool _isSaving = false;
  String? _savingError;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Enter the guest name.';
    }

    if (name.length > 100) {
      return 'The name cannot exceed 100 characters.';
    }

    return null;
  }

  Future<void> _saveGuest() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final userId = ref.read(authenticationStateProvider).value?.uid;

    if (userId == null) {
      setState(() {
        _savingError = 'You must be signed in.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _savingError = null;
    });

    try {
      await ref
          .read(groupRepositoryProvider)
          .createGroupGuest(
            groupId: widget.groupId,
            displayName: _nameController.text,
            createdBy: userId,
          );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (error, stackTrace) {
      debugPrint('Create group guest error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
        _savingError = error is FirebaseFunctionsException &&
                error.code == 'resource-exhausted'
            ? 'This group already has the maximum of 25 participants.'
            : 'Unable to add the guest. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 340,
          maxHeight: screenHeight - bottomInset - 32,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Add guest',
                        style: TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 28,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isSaving
                          ? null
                          : () {
                              Navigator.of(context).pop();
                            },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColours.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Use a guest for someone who has not joined DuitWise.',
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 18,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 24),
                AppFormFieldShadow(
                  child: TextFormField(
                    controller: _nameController,
                    enabled: !_isSaving,
                    autofocus: true,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 18,
                    ),
                    decoration: AppStyles.formFieldDecoration(
                      labelText: 'Guest name',
                    ),
                    validator: _validateName,
                    onFieldSubmitted: (_) {
                      if (!_isSaving) {
                        _saveGuest();
                      }
                    },
                  ),
                ),
                if (_savingError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _savingError!,
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.deleteRed,
                      fontSize: 17,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _saveGuest,
                  style: AppStyles.primaryActionButton,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            color: AppColours.ink,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.person_add_outlined, size: 18),
                  label: Text(_isSaving ? 'Adding...' : 'Add guest'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveInvitationsCard extends ConsumerWidget {
  const _ActiveInvitationsCard({required this.groupId});

  final String groupId;

  Future<void> _revokeInvitation(
    BuildContext context,
    WidgetRef ref,
    GroupInvitation invitation,
  ) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Revoke invitation?',
      message:
          'Invitation ending ${invitation.codeHint} will no longer allow new members to join.',
      cancelLabel: 'Keep',
      confirmLabel: 'Revoke',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final succeeded = await ref
        .read(groupInvitationControllerProvider.notifier)
        .revokeInvitation(invitationId: invitation.id, groupId: groupId);

    if (!context.mounted) {
      return;
    }
    if (succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Invitation revoked successfully.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to revoke the invitation. Please try again.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invitationsValue = ref.watch(groupInvitationsProvider(groupId));
    final controllerState = ref.watch(groupInvitationControllerProvider);
    final isUpdating = controllerState.isLoading;
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: invitationsValue.when(
        loading: () => const SizedBox(
          height: 120,
          child: Center(
            child: CircularProgressIndicator(
              color: AppColours.signInYellow,
              strokeWidth: 3,
            ),
          ),
        ),
        error: (error, stackTrace) {
          debugPrint('Group invitations error: $error');
          debugPrintStack(
            label: 'Group invitations stack trace',
            stackTrace: stackTrace,
          );

          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColours.deleteRed,
                  size: 34,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Unable to load active invitations.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 13),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.invalidate(groupInvitationsProvider(groupId));
                  },
                  style: AppStyles.neutralActionButton,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Try again'),
                ),
              ],
            ),
          );
        },
        data: (invitations) {
          return _CollapsibleParticipantSection(
            icon: Icons.link_rounded,
            title: 'Active invitations',
            count: invitations.length,
            child: invitations.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(
                          Icons.link_off_rounded,
                          color: AppColours.mutedText,
                          size: 29,
                        ),
                        SizedBox(height: 7),
                        Text(
                          'No active invitations.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.mutedText,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (
                        var index = 0;
                        index < invitations.length;
                        index++
                      ) ...[
                        _InvitationRow(
                          invitation: invitations[index],
                          isUpdating: isUpdating,
                          onRevoke: () {
                            _revokeInvitation(context, ref, invitations[index]);
                          },
                        ),
                        if (index != invitations.length - 1)
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColours.progressTrack,
                          ),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _InvitationRow extends StatelessWidget {
  const _InvitationRow({
    required this.invitation,
    required this.isUpdating,
    required this.onRevoke,
  });

  final GroupInvitation invitation;
  final bool isUpdating;
  final VoidCallback onRevoke;

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 10, 11),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.link_rounded,
              color: AppColours.ink,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invitation ending ${invitation.codeHint}',
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 19,
                    height: 1.1,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${invitation.useCount}/${invitation.maximumUses} joins · '
                  'Expires ${_formatDate(invitation.expiresAt)}',
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 16,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Revoke invitation',
            visualDensity: VisualDensity.compact,
            onPressed: isUpdating ? null : onRevoke,
            icon: isUpdating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColours.deleteRed,
                    size: 22,
                  ),
          ),
        ],
      ),
    );
  }
}

class _GroupMemberRow extends StatelessWidget {
  const _GroupMemberRow({required this.member, required this.isCurrentUser});
  final GroupMember member;
  final bool isCurrentUser;
  String get _initial {
    final trimmedName = member.displayNameSnapshot.trim();
    if (trimmedName.isEmpty) {
      return '?';
    }
    return trimmedName[0].toUpperCase();
  }

  String get _roleLabel {
    return switch (member.role) {
      GroupMemberRole.owner => 'Owner',
      GroupMemberRole.member => 'Member',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = member.role == GroupMemberRole.owner;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              _initial,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 18,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 7,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  member.displayNameSnapshot,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 19,
                    height: 1.1,
                    letterSpacing: 0.4,
                  ),
                ),
                if (isCurrentUser)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColours.signInYellow,
                      border: Border.all(color: AppColours.ink, width: 1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'You',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 14,
                        height: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(
              color: isOwner ? AppColours.signInYellow : AppColours.white,
              border: Border.all(color: AppColours.ink, width: 1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _roleLabel,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 15,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateInvitationDialog extends ConsumerStatefulWidget {
  const _CreateInvitationDialog({required this.groupId});

  final String groupId;

  @override
  ConsumerState<_CreateInvitationDialog> createState() {
    return _CreateInvitationDialogState();
  }
}

class _CreateInvitationDialogState
    extends ConsumerState<_CreateInvitationDialog> {
  final String _operationKey = const Uuid().v4();

  int _validityDays = 7;
  int _maximumUses = 5;
  CreatedGroupInvitation? _createdInvitation;
  bool _hasCopiedCode = false;

  String _formatExpiry(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year}';
  }

  Future<void> _createInvitation() async {
    final invitation = await ref
        .read(groupInvitationControllerProvider.notifier)
        .createInvitation(
          groupId: widget.groupId,
          validityDays: _validityDays,
          maximumUses: _maximumUses,
          operationKey: _operationKey,
        );

    if (!mounted || invitation == null) {
      return;
    }

    setState(() {
      _createdInvitation = invitation;
      _hasCopiedCode = false;
    });
  }

  Future<void> _copyCode() async {
    final invitation = _createdInvitation;

    if (invitation == null) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: invitation.code));

    if (!mounted) {
      return;
    }

    setState(() {
      _hasCopiedCode = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Invitation code copied.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  Future<void> _closeDialog() async {
    final invitation = _createdInvitation;

    if (invitation == null || _hasCopiedCode) {
      Navigator.of(context).pop();
      return;
    }

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Close without copying?',
      message:
          'This code is shown only once. Copy it now or create another invitation later.',
      cancelLabel: 'Stay',
      confirmLabel: 'Close',
      destructive: false,
      confirmButtonStyle: AppStyles.neutralActionButton,
    );

    if (!confirmed || !mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final invitationState = ref.watch(groupInvitationControllerProvider);
    final isCreating = invitationState.isLoading;
    final invitation = _createdInvitation;
    final canLeave = invitation == null || _hasCopiedCode;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: canLeave,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _closeDialog();
        }
      },
      child: Dialog(
        backgroundColor: AppColours.paleYellow,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColours.ink, width: 1),
          borderRadius: BorderRadius.circular(19),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 340,
            maxHeight: screenHeight - bottomInset - 32,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 17, 22, 28),
            child: invitation == null
                ? _buildSettings(isCreating)
                : _buildCreatedInvitation(invitation),
          ),
        ),
      ),
    );
  }

  Widget _buildSettings(bool isCreating) {
    final invitationState = ref.watch(groupInvitationControllerProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Invite members',
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 28,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: isCreating ? null : _closeDialog,
              icon: const Icon(Icons.close_rounded, color: AppColours.ink),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Create a code to invite others to this group.',
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.mutedText,
            fontSize: 18,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 25),
        AppFormFieldShadow(
          child: DropdownButtonFormField<int>(
            initialValue: _validityDays,
            decoration: AppStyles.formFieldDecoration(
              labelText: 'Valid for',
              suffixText: 'days',
            ),
            dropdownColor: AppColours.white,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 18,
            ),
            items: const [
              DropdownMenuItem(value: 1, child: Text('1')),
              DropdownMenuItem(value: 3, child: Text('3')),
              DropdownMenuItem(value: 7, child: Text('7')),
              DropdownMenuItem(value: 14, child: Text('14')),
              DropdownMenuItem(value: 30, child: Text('30')),
            ],
            onChanged: isCreating
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _validityDays = value;
                      });
                    }
                  },
          ),
        ),
        const SizedBox(height: 18),
        AppFormFieldShadow(
          child: DropdownButtonFormField<int>(
            initialValue: _maximumUses,
            decoration: AppStyles.formFieldDecoration(
              labelText: 'Maximum joins for this code',
            ),
            dropdownColor: AppColours.white,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 18,
            ),
            items: const [
              DropdownMenuItem(value: 1, child: Text('1 person')),
              DropdownMenuItem(value: 3, child: Text('3 people')),
              DropdownMenuItem(value: 5, child: Text('5 people')),
              DropdownMenuItem(value: 10, child: Text('10 people')),
              DropdownMenuItem(value: 15, child: Text('15 people')),
              DropdownMenuItem(value: 20, child: Text('20 people')),
              DropdownMenuItem(value: 25, child: Text('25 people')),
            ],
            onChanged: isCreating
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _maximumUses = value;
                      });
                    }
                  },
          ),
        ),
        if (invitationState.hasError) ...[
          const SizedBox(height: 14),
          const Text(
            'Unable to create the invitation. Please try again.',
            style: TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.deleteRed,
              fontSize: 18,
            ),
          ),
        ],
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: isCreating ? null : _createInvitation,
          style: AppStyles.primaryActionButton,
          icon: isCreating
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    color: AppColours.ink,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.link_rounded, size: 18),
          label: Text(isCreating ? 'Creating...' : 'Create invitation'),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildCreatedInvitation(CreatedGroupInvitation invitation) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Invitation ready',
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 28,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: _closeDialog,
              icon: const Icon(Icons.close_rounded, color: AppColours.ink),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _hasCopiedCode
              ? 'The invitation code has been copied.'
              : 'This code is shown only once. Copy it before closing.',
          style: TextStyle(
            fontFamily: 'Farsan',
            color: _hasCopiedCode
                ? AppColours.activeGreen
                : AppColours.deleteRed,
            fontSize: 18,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
          decoration: AppStyles.outlinedSurface(
            color: AppColours.white,
            radius: 19,
          ),
          child: Column(
            children: [
              const Text(
                'Invitation code',
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 5),
              SelectableText(
                invitation.code,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Expires ${_formatExpiry(invitation.expiresAt)} - '
                '${invitation.maximumUses} uses',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _copyCode,
          style: AppStyles.primaryActionButton,
          icon: Icon(
            _hasCopiedCode ? Icons.check_rounded : Icons.copy_rounded,
            size: 17,
          ),
          label: Text(_hasCopiedCode ? 'Code copied' : 'Copy invitation code'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _closeDialog,
          style: AppStyles.neutralActionButton,
          child: const Text('Close'),
        ),
      ],
    );
  }
}
