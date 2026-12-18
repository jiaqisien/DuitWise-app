import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';

class AuthFormField extends StatelessWidget {
  const AuthFormField({
    required this.controller,
    required this.hintText,
    required this.prefixIcon,
    required this.enabled,
    required this.validator,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.obscureText = false,
    this.suffixIcon,
    this.onFieldSubmitted,
    this.inputFormatters,
    this.maxLength,
    this.isDense = true,
    this.verticalPadding = 9,
    this.shadowTop = 0,
    this.shadowHorizontalInset = 0,
    this.shadowHeight = 44,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData prefixIcon;
  final bool enabled;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final bool obscureText;
  final Widget? suffixIcon;
  final ValueChanged<String>? onFieldSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final bool isDense;
  final double verticalPadding;
  final double shadowTop;
  final double shadowHorizontalInset;
  final double shadowHeight;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppStyles.cardRadius)),
      borderSide: AppStyles.thinOutline,
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: shadowTop,
          left: shadowHorizontalInset,
          right: shadowHorizontalInset,
          height: shadowHeight,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(
                Radius.circular(AppStyles.cardRadius),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x30000000),
                  offset: Offset(0, 1),
                  blurRadius: 1,
                ),
              ],
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          autocorrect: autocorrect,
          obscureText: obscureText,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
          style: const TextStyle(
            color: AppColours.ink,
            fontSize: 20,
            letterSpacing: 1,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              color: AppColours.ink,
              fontSize: 20,
              letterSpacing: 1,
            ),
            prefixIcon: Icon(prefixIcon, color: AppColours.ink, size: 21),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColours.white,
            isDense: isDense,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 18,
              vertical: verticalPadding,
            ),
            errorMaxLines: 2,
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
          ),
        ),
      ],
    );
  }
}
