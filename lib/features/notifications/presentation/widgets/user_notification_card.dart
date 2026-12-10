import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../domain/entities/user_notification.dart';

class UserNotificationCard extends StatelessWidget {
  const UserNotificationCard({
    required this.notification,
    required this.onTap,
    super.key,
  });

  final UserNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = notification.isRead
        ? AppColours.white
        : AppColours.paleYellow;

    return Semantics(
      button: true,
      label: notification.isRead
          ? notification.title
          : 'Unread notification: ${notification.title}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 99),
        decoration: AppStyles.outlinedSurface(color: backgroundColor),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppStyles.cardRadius),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppStyles.cardRadius),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.title,
                          style: const TextStyle(
                            fontSize: 21,
                            color: AppColours.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notification.message,
                          style: const TextStyle(
                            fontSize: 17,
                            height: 1.2,
                            color: AppColours.ink,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _formatCreatedAt(notification.createdAt),
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColours.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!notification.isRead) ...[
                    const SizedBox(width: 12),
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: CircleAvatar(
                        radius: 6,
                        backgroundColor: AppColours.coral,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatCreatedAt(DateTime createdAt) {
    return DateFormat('dd MMM yyyy • h:mm a').format(createdAt.toLocal());
  }
}
