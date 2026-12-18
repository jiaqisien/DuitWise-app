import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';

class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      width: double.infinity,
      color: AppColours.paleYellow,
      alignment: Alignment.center,
      child: ClipRect(
        child: Align(
          alignment: Alignment.center,
          heightFactor: 0.41,
          child: Image.asset(
            'assets/images/DuitWise.png',
            height: 80,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
