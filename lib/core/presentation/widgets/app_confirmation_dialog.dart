import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';
import '../../../app/app_styles.dart';

Future<bool> showAppConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Keep',
  String confirmLabel = 'Delete',
  bool destructive = true,
  bool confirmFirst = false,
  ButtonStyle? confirmButtonStyle,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: AppColours.paleYellow,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColours.ink, width: 1),
          borderRadius: BorderRadius.circular(19),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 34),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    tooltip: 'Close',
                    icon: const Icon(
                      Icons.close,
                      color: AppColours.ink,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 25,
                    letterSpacing: 0.75,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                    letterSpacing: 0.5,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 22),
                if (confirmFirst) ...[
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true);
                    },
                    style:
                        confirmButtonStyle ??
                        (destructive
                            ? AppStyles.destructiveActionButton
                            : AppStyles.primaryActionButton),
                    icon: Icon(
                      destructive ? Icons.delete_outline : Icons.check,
                      size: 17,
                    ),
                    label: Text(confirmLabel),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    style: AppStyles.primaryActionButton,
                    child: Text(cancelLabel),
                  ),
                ] else ...[
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    style: AppStyles.primaryActionButton,
                    child: Text(cancelLabel),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true);
                    },
                    style:
                        confirmButtonStyle ??
                        (destructive
                            ? AppStyles.destructiveActionButton
                            : AppStyles.primaryActionButton),
                    icon: Icon(
                      destructive ? Icons.delete_outline : Icons.check,
                      size: 17,
                    ),
                    label: Text(confirmLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  return confirmed ?? false;
}
