// This screen displays in-app notifications and supports all and unread filters.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_colours.dart';
import '../../application/notification_providers.dart';
import '../../domain/entities/user_notification.dart';
import '../widgets/notification_filter_bar.dart';
import '../widgets/user_notification_card.dart';
import '../../../../core/presentation/widgets/app_section_header.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../budgets/application/budget_providers.dart';
import '../../../groups/application/group_expense_providers.dart';
import '../../../groups/application/group_providers.dart';
import '../../../groups/presentation/screens/group_expense_details_screen.dart';
import '../../../recurring_expenses/application/recurring_expense_providers.dart';
import '../../../../core/presentation/widgets/app_brand_header.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotificationFilter _selectedFilter = NotificationFilter.all;

  Future<void> _openNotification(UserNotification notification) async {
    try {
      await ref.read(markNotificationAsReadProvider).call(notification);

      final referenceType = notification.referenceType;

      if (referenceType == null) {
        return;
      }

      if (referenceType == 'recurring_expense') {
        final recurringExpenseId = notification.referenceId;

        if (recurringExpenseId == null || recurringExpenseId.isEmpty) {
          _showMessage(
            'This notification does not contain a recurring expense reference.',
          );
          return;
        }

        final recurringExpense = await ref
            .read(getRecurringExpenseProvider)
            .call(
              ownerId: notification.ownerId,
              recurringExpenseId: recurringExpenseId,
            );

        if (!mounted) {
          return;
        }

        if (recurringExpense == null) {
          _showMessage('The related recurring expense is no longer available.');
          return;
        }

        await context.push(
          AppRoutes.recurringExpenseDetails,
          extra: recurringExpense,
        );

        return;
      }

      if (referenceType == 'group') {
        final groupId = notification.referenceId;

        if (groupId == null || groupId.isEmpty) {
          _showMessage('This notification does not contain a group reference.');
          return;
        }

        final group = await ref.read(getGroupProvider).call(groupId: groupId);

        if (!mounted) {
          return;
        }

        if (group == null) {
          _showMessage('The related group is no longer available.');
          return;
        }

        await context.push(AppRoutes.groupDetails, extra: group);

        return;
      }

      if (referenceType == 'group_expense') {
        final referenceParts = notification.referenceId?.split('/');

        if (referenceParts == null || referenceParts.length != 2) {
          _showMessage(
            'This notification does not contain a group expense reference.',
          );
          return;
        }

        final groupId = referenceParts[0];
        final expenseId = referenceParts[1];
        final group = await ref.read(getGroupProvider).call(groupId: groupId);
        final expense = await ref.read(
          groupExpenseProvider((groupId: groupId, expenseId: expenseId)).future,
        );

        if (!mounted) {
          return;
        }

        if (group == null || expense == null) {
          _showMessage('The related group expense is no longer available.');
          return;
        }

        await context.push(
          AppRoutes.groupExpenseDetails,
          extra: GroupExpenseDetailsArguments(
            group: group,
            expenseId: expenseId,
          ),
        );

        return;
      }

      if (referenceType != 'budget') {
        _showMessage(
          'The related ${referenceType.replaceAll('_', ' ')} page '
          'is not available yet.',
        );
        return;
      }

      final budgetId = notification.referenceId;

      if (budgetId == null || budgetId.isEmpty) {
        _showMessage('This notification does not contain a budget reference.');
        return;
      }

      final budget = await ref
          .read(getBudgetProvider)
          .call(ownerId: notification.ownerId, budgetId: budgetId);

      if (!mounted) {
        return;
      }

      if (budget == null) {
        _showMessage('The related budget is no longer available.');
        return;
      }

      await context.push(AppRoutes.budgetDetails, extra: budget);
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage('The notification could not be opened.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(userNotificationsProvider);
    final notifications =
        notificationsAsync.value ?? const <UserNotification>[];

    final unreadCount = notifications
        .where((notification) => !notification.isRead)
        .length;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth >= 600 ? 40.0 : 22.0;

    return ColoredBox(
      color: AppColours.paleYellow,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: AppColours.background,
          child: Column(
            children: [
              const AppBrandHeader(),
              AppSectionHeader(title: 'Notifications', onBack: widget.onBack),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  16,
                  horizontalPadding,
                  14,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: NotificationFilterBar(
                    selectedFilter: _selectedFilter,
                    unreadCount: unreadCount,
                    onFilterSelected: (filter) {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                  ),
                ),
              ),
              Expanded(
                child: notificationsAsync.when(
                  data: (notifications) {
                    final visibleNotifications =
                        _selectedFilter == NotificationFilter.unread
                        ? notifications
                              .where((notification) => !notification.isRead)
                              .toList()
                        : notifications;

                    if (visibleNotifications.isEmpty) {
                      return _EmptyNotifications(
                        showingUnread:
                            _selectedFilter == NotificationFilter.unread,
                      );
                    }

                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        2,
                        horizontalPadding,
                        32,
                      ),
                      itemCount: visibleNotifications.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 20),
                      itemBuilder: (context, index) {
                        final notification = visibleNotifications[index];

                        return UserNotificationCard(
                          notification: notification,
                          onTap: () {
                            unawaited(_openNotification(notification));
                          },
                        );
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => _NotificationError(
                    onRetry: () {
                      ref.invalidate(userNotificationsProvider);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications({required this.showingUnread});

  final bool showingUnread;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.translate(
        offset: const Offset(0, -35),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.notifications_none_outlined,
                size: 52,
                color: AppColours.mutedText,
              ),
              const SizedBox(height: 12),
              Text(
                showingUnread
                    ? 'You have read every notification.'
                    : 'You do not have any notifications yet.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColours.ink,
                  fontSize: 20,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationError extends StatelessWidget {
  const _NotificationError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'The notifications could not be loaded.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
