import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';

class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 55,
      width: double.infinity,
      color: AppColours.paleYellow,
      alignment: Alignment.center,
      child: Image.asset(
        'assets/images/DuitWise.png',
        width: 92,
        fit: BoxFit.contain,
      ),
    );
  }
}
