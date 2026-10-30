import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';
import '../../../app/app_styles.dart';
import 'app_form_field_shadow.dart';

class AppDateFormField extends StatelessWidget {
  const AppDateFormField({
    required this.title,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String title;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppFormFieldShadow(
      child: TextFormField(
        key: ValueKey('$title-$value'),
        initialValue: value,
        readOnly: true,
        enabled: onTap != null,
        style: const TextStyle(
          fontFamily: 'Farsan',
          color: AppColours.ink,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
        decoration: AppStyles.formFieldDecoration(
          labelText: title,
          suffixIcon: const Icon(
            Icons.calendar_today_outlined,
            color: AppColours.ink,
            size: 18,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
