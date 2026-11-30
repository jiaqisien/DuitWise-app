import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    required this.title,
    this.onBack,
    this.trailing,
    super.key,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      width: double.infinity,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColours.paleYellow,
          border: Border(
            top: BorderSide(color: AppColours.ink, width: 1),
            bottom: BorderSide(color: AppColours.ink, width: 1),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 24,
                  height: 1,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            if (onBack != null)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onBack,
                  tooltip: 'Back',
                  padding: const EdgeInsets.only(left: 12),
                  constraints: const BoxConstraints(
                    minWidth: 46,
                    minHeight: 46,
                  ),
                  icon: const Icon(
                    Icons.arrow_back,
                    color: AppColours.ink,
                    size: 23,
                  ),
                ),
              ),
            if (trailing != null)
              Align(alignment: Alignment.centerRight, child: trailing),
          ],
        ),
      ),
    );
  }
}
