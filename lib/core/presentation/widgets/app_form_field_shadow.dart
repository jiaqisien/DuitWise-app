import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';
import '../../../app/app_styles.dart';

class AppFormFieldShadow extends StatelessWidget {
  const AppFormFieldShadow({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 33,
            decoration: BoxDecoration(
              color: AppColours.white,
              borderRadius: BorderRadius.circular(19),
              boxShadow: const [AppStyles.gentleShadow],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
