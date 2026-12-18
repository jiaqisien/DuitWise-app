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
      final screenHeight = MediaQuery.sizeOf(dialogContext).height;
      final bottomInset = MediaQuery.viewInsetsOf(dialogContext).bottom;
      final isShortScreen = screenHeight < 500;

      return Dialog(
        backgroundColor: AppColours.paleYellow,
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
            padding: EdgeInsets.fromLTRB(
              22,
              isShortScreen ? 8 : 14,
              22,
              isShortScreen ? 28 : 34,
            ),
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
                    visualDensity: isShortScreen
                        ? VisualDensity.compact
                        : VisualDensity.standard,
                    icon: Icon(
                      Icons.close,
                      color: AppColours.ink,
                      size: isShortScreen ? 24 : 28,
                    ),
                  ),
                ),
                SizedBox(height: isShortScreen ? 2 : 4),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 25,
                    letterSpacing: 0.75,
                  ),
                ),
                SizedBox(height: isShortScreen ? 6 : 10),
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
                SizedBox(height: isShortScreen ? 14 : 22),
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
                  SizedBox(height: isShortScreen ? 8 : 12),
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
                  SizedBox(height: isShortScreen ? 8 : 12),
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
