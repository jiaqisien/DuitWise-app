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
    this.mascotHeight = 197,
    this.mascotHeightFactor = 0.49,
    this.mascotBottomSpacing = 0,
    this.mascotVerticalOffset = 0,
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
  final double mascotHeight;
  final double mascotHeightFactor;
  final double mascotBottomSpacing;
  final double mascotVerticalOffset;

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
                        ClipRect(
                          child: Align(
                            alignment: Alignment.center,
                            heightFactor: 0.41,
                            child: Image.asset(
                              'assets/images/DuitWise.png',
                              height: 150,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Transform.translate(
                          offset: Offset(0, mascotVerticalOffset),
                          child: ClipRect(
                            child: Align(
                              alignment: Alignment.center,
                              heightFactor: mascotHeightFactor,
                              child: Image.asset(
                                mascotAsset,
                                height: mascotHeight,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        if (mascotBottomSpacing > 0)
                          SizedBox(height: mascotBottomSpacing),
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
