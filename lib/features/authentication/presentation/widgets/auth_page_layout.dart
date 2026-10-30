import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';
import 'curved_auth_title.dart';

class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({
    required this.formKey,
    required this.title,
    required this.titleFontSize,
    required this.curveHeight,
    required this.rotationAmount,
    required this.characterSpacing,
    required this.mascotAsset,
    required this.children,
    this.topSpacing = 0,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final String title;
  final double titleFontSize;
  final double curveHeight;
  final double rotationAmount;
  final double characterSpacing;
  final String mascotAsset;
  final List<Widget> children;
  final double topSpacing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColours.paleYellow,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight = constraints.maxHeight > 88
                ? constraints.maxHeight - 88
                : 0.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(31, 40, 36, 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 375,
                    minHeight: availableHeight,
                  ),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (topSpacing > 0) SizedBox(height: topSpacing),
                        CurvedAuthTitle(
                          text: title,
                          fontSize: titleFontSize,
                          curveHeight: curveHeight,
                          rotationAmount: rotationAmount,
                          characterSpacing: characterSpacing,
                        ),
                        const SizedBox(height: 10),
                        Image.asset(
                          'assets/images/DuitWise.png',
                          width: 130,
                          height: 50,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 10),
                        Image.asset(
                          mascotAsset,
                          width: 105,
                          height: 95,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 15),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AuthNavigationLink extends StatelessWidget {
  const AuthNavigationLink({
    required this.text,
    required this.onPressed,
    super.key,
  });

  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColours.ink,
        textStyle: const TextStyle(
          fontFamily: 'Farsan',
          fontSize: 18,
          fontWeight: FontWeight.w400,
          letterSpacing: 1,
          decoration: TextDecoration.underline,
          decorationColor: AppColours.ink,
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Farsan',
          fontSize: 18,
          fontWeight: FontWeight.w400,
          letterSpacing: 1,
          decoration: TextDecoration.underline,
          decorationColor: AppColours.ink,
        ),
      ),
    );
  }
}
