import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
    this.height = 38,
    this.progressSize = 18,
    super.key,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;
  final double height;
  final double progressSize;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: AppStyles.outlinedSurface(
          color: AppColours.signInYellow,
          radius: AppStyles.cardRadius,
        ),
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(AppStyles.cardRadius),
          hoverColor: AppColours.white.withValues(alpha: 0.18),
          highlightColor: AppColours.ink.withValues(alpha: 0.08),
          splashColor: AppColours.ink.withValues(alpha: 0.12),
          child: SizedBox(
            height: height,
            child: Center(
              child: isLoading
                  ? SizedBox.square(
                      dimension: progressSize,
                      child: const CircularProgressIndicator(
                        color: AppColours.ink,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        color: AppColours.ink,
                        fontSize: 20,
                        letterSpacing: 1,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
