import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';

enum NotificationFilter { all, unread }

class NotificationFilterBar extends StatelessWidget {
  const NotificationFilterBar({
    required this.selectedFilter,
    required this.unreadCount,
    required this.onFilterSelected,
    super.key,
  });

  final NotificationFilter selectedFilter;
  final int unreadCount;
  final ValueChanged<NotificationFilter> onFilterSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _FilterPill(
          label: 'All',
          selected: selectedFilter == NotificationFilter.all,
          onTap: () {
            onFilterSelected(NotificationFilter.all);
          },
        ),
        const SizedBox(width: 12),
        _FilterPill(
          label: 'Unread',
          selected: selectedFilter == NotificationFilter.unread,
          badgeCount: unreadCount,
          onTap: () {
            onFilterSelected(NotificationFilter.unread);
          },
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: AppStyles.outlinedSurface(
              color: selected ? AppColours.signInYellow : AppColours.white,
              radius: AppStyles.controlRadius,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppStyles.controlRadius),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppStyles.controlRadius),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 4,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      letterSpacing: 1,
                      height: 1,
                      color: AppColours.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              top: -7,
              right: -7,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: const BoxDecoration(
                  color: AppColours.coral,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(
                    color: AppColours.white,
                    fontSize: 11,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
