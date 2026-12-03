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
    return SizedBox(
      height: height,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: AppStyles.primaryActionButton,
        child: isLoading
            ? SizedBox.square(
                dimension: progressSize,
                child: const CircularProgressIndicator(
                  color: AppColours.ink,
                  strokeWidth: 2,
                ),
              )
            : Text(label),
      ),
    );
  }
}
