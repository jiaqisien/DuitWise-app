import 'package:flutter/material.dart';

import 'app_colours.dart';

abstract final class AppStyles {
  static const double cardRadius = 19;
  static const double controlRadius = 999;

  static const BorderSide thinOutline = BorderSide(
    color: AppColours.ink,
    width: 1,
  );

  static const BoxShadow gentleShadow = BoxShadow(
    color: Color(0x40000000),
    offset: Offset(0, 4),
    blurRadius: 1,
    spreadRadius: 0,
  );

  static BoxDecoration outlinedSurface({
    Color color = AppColours.white,
    double radius = cardRadius,
  }) {
    return BoxDecoration(
      color: color,
      border: Border.all(color: AppColours.ink, width: 1),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [gentleShadow],
    );
  }

  static final ButtonStyle primaryActionButton = FilledButton.styleFrom(
    foregroundColor: AppColours.ink,
    backgroundColor: AppColours.signInYellow,
    disabledForegroundColor: AppColours.mutedText,
    disabledBackgroundColor: AppColours.progressTrack,
    minimumSize: const Size.fromHeight(38),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    side: const BorderSide(color: AppColours.ink, width: 1),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
    elevation: 4,
    shadowColor: const Color(0x40000000),
    textStyle: const TextStyle(
      fontFamily: 'Farsan',
      fontSize: 20,
      fontWeight: FontWeight.w400,
      letterSpacing: 1,
    ),
  );

  static final ButtonStyle neutralActionButton = OutlinedButton.styleFrom(
    foregroundColor: AppColours.ink,
    backgroundColor: AppColours.white,
    disabledForegroundColor: AppColours.mutedText,
    minimumSize: const Size.fromHeight(38),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    side: const BorderSide(color: AppColours.ink, width: 1),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
    textStyle: const TextStyle(
      fontFamily: 'Farsan',
      fontSize: 20,
      fontWeight: FontWeight.w400,
      letterSpacing: 1,
    ),
  );

  static final ButtonStyle successActionButton = neutralActionButton.copyWith(
    backgroundColor: const WidgetStatePropertyAll(AppColours.healthyGreen),
  );

  static final ButtonStyle destructiveActionButton = OutlinedButton.styleFrom(
    foregroundColor: AppColours.deleteRed,
    backgroundColor: AppColours.white,
    disabledForegroundColor: AppColours.mutedText,
    minimumSize: const Size.fromHeight(38),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    side: const BorderSide(color: AppColours.ink, width: 1),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
    textStyle: const TextStyle(
      fontFamily: 'Farsan',
      fontSize: 20,
      fontWeight: FontWeight.w400,
      letterSpacing: 1,
    ),
  );

  static InputDecoration formFieldDecoration({
    required String labelText,
    String? prefixText,
    String? suffixText,
    Widget? suffixIcon,
  }) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(19)),
      borderSide: BorderSide(color: AppColours.ink, width: 1),
    );

    return InputDecoration(
      labelText: labelText,
      prefixText: prefixText,
      suffixText: suffixText,
      suffixStyle: const TextStyle(
        fontFamily: 'Farsan',
        color: AppColours.ink,
        fontSize: 18,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColours.white,
      isDense: true,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: const TextStyle(
        color: AppColours.ink,
        fontSize: 18,
        letterSpacing: 0.75,
      ),
      floatingLabelStyle: const TextStyle(
        color: AppColours.ink,
        fontSize: 18,
        letterSpacing: 0.75,
      ),
      prefixStyle: const TextStyle(
        color: AppColours.ink,
        fontSize: 18,
        letterSpacing: 0.5,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      border: border,
      enabledBorder: border,
      focusedBorder: border,
      disabledBorder: border,
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColours.error, width: 1),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColours.error, width: 1),
      ),
    );
  }

  static const LinearGradient yellowGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      AppColours.balanceGradientEdge,
      AppColours.balanceGradientCentre,
      AppColours.balanceGradientEdge,
    ],
    stops: [0, 0.5, 1],
  );
}
