import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';
import 'app_brand_header.dart';
import 'app_section_header.dart';

class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    required this.title,
    required this.onBack,
    required this.child,
    this.floatingActionButton,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final Widget child;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColours.background,
      body: ColoredBox(
        color: AppColours.paleYellow,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const AppBrandHeader(),
              AppSectionHeader(title: title, onBack: onBack),
              Expanded(
                child: ColoredBox(color: AppColours.background, child: child),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
