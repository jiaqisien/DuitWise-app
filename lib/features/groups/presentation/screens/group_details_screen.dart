import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_detail_row.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_member.dart';
import '../../domain/entities/group_enums.dart';

class GroupDetailsScreen extends ConsumerWidget {
  const GroupDetailsScreen({
    required this.group,
    super.key,
  });

  final ExpenseGroup group;

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Not available';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  void _showInvitationMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Group invitations will be added in the next step.',
          style: TextStyle(
            fontFamily: 'Farsan',
            fontSize: 18,
          ),
        ),
      ),
    );
  }

  void _showExpenseMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Group expense entry will be added after invitations.',
          style: TextStyle(
            fontFamily: 'Farsan',
            fontSize: 18,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppPageScaffold(
      title: 'Group details',
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(33, 30, 20, 40),
        children: [
          _EntranceAnimation(
            child: _GroupSummaryCard(group: group),
          ),
          const SizedBox(height: 14),
          _EntranceAnimation(
            duration: const Duration(milliseconds: 380),
            child: _GroupInformationCard(
              group: group,
              formattedCreatedDate: _formatDate(group.createdAt),
            ),
          ),
          const SizedBox(height: 14),
          _EntranceAnimation(
            duration: const Duration(milliseconds: 450),
            child: _GroupMembersCard(groupId: group.id),
          ),
          const SizedBox(height: 34),
          _EntranceAnimation(
            duration: const Duration(milliseconds: 520),
            child: FilledButton.icon(
              onPressed: () {
                _showInvitationMessage(context);
              },
              style: AppStyles.primaryActionButton,
              icon: const Icon(
                Icons.person_add_alt_1_outlined,
                size: 17,
              ),
              label: const Text('Invite members'),
            ),
          ),
          const SizedBox(height: 12),
          _EntranceAnimation(
            duration: const Duration(milliseconds: 590),
            child: OutlinedButton.icon(
              onPressed: () {
                _showExpenseMessage(context);
              },
              style: AppStyles.neutralActionButton,
              icon: const Icon(
                Icons.receipt_long_outlined,
                size: 17,
              ),
              label: const Text('Add group expense'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntranceAnimation extends StatelessWidget {
  const _EntranceAnimation({
    required this.child,
    this.duration = const Duration(milliseconds: 300),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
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

class _GroupSummaryCard extends StatelessWidget {
  const _GroupSummaryCard({
    required this.group,
  });

  final ExpenseGroup group;

  @override
  Widget build(BuildContext context) {
    final isActive = group.status == GroupStatus.active;
    final statusColour = isActive
        ? AppColours.activeGreen
        : AppColours.ink;

    return Container(
      constraints: const BoxConstraints(minHeight: 142),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 12,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColours.paleYellow,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.groups_rounded,
                color: AppColours.ink,
                size: 25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              group.name,
              softWrap: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 25,
                height: 1,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Shared expense group',
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.mutedText,
                fontSize: 18,
                height: 1,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColours.white,
                border: Border.all(
                  color: statusColour,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isActive
                        ? Icons.check
                        : Icons.archive_outlined,
                    color: statusColour,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isActive ? 'Active' : 'Archived',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: statusColour,
                      fontSize: 18,
                      height: 1,
                      letterSpacing: 0.5,
                    ),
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

class _GroupInformationCard extends StatelessWidget {
  const _GroupInformationCard({
    required this.group,
    required this.formattedCreatedDate,
  });

  final ExpenseGroup group;
  final String formattedCreatedDate;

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
            icon: Icons.payments_outlined,
            label: 'Default currency',
            value: group.defaultCurrency,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Created on',
            value: formattedCreatedDate,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.verified_user_outlined,
            label: 'Group status',
            value: group.status == GroupStatus.active
                ? 'Active'
                : 'Archived',
          ),
        ],
      ),
    );
  }
}

class _GroupMembersCard extends ConsumerWidget {
  const _GroupMembersCard({
    required this.groupId,
  });

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersValue = ref.watch(
      groupMembersProvider(groupId),
    );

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
                    ref.invalidate(
                      groupMembersProvider(groupId),
                    );
                  },
                  style: AppStyles.neutralActionButton,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 17,
                  ),
                  label: const Text('Try again'),
                ),
              ],
            ),
          );
        },
        data: (members) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  14,
                  16,
                  12,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Group members',
                        style: TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 22,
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
                        color: AppColours.signInYellow,
                        border: Border.all(
                          color: AppColours.ink,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        members.length.toString(),
                        style: const TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 17,
                          height: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColours.progressTrack,
              ),
              if (members.isEmpty)
                const Padding(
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
              else
                for (
                  var index = 0;
                  index < members.length;
                  index++
                ) ...[
                  _GroupMemberRow(
                    member: members[index],
                  ),
                  if (index != members.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColours.progressTrack,
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _GroupMemberRow extends StatelessWidget {
  const _GroupMemberRow({
    required this.member,
  });

  final GroupMember member;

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
            width: 36,
            height: 36,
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
                fontSize: 21,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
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
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: isOwner
                  ? AppColours.signInYellow
                  : AppColours.white,
              border: Border.all(
                color: AppColours.ink,
                width: 1,
              ),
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