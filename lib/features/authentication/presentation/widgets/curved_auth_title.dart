import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';

class CurvedAuthTitle extends StatelessWidget {
  const CurvedAuthTitle({
    required this.text,
    required this.fontSize,
    required this.curveHeight,
    required this.rotationAmount,
    required this.characterSpacing,
    super.key,
  });

  final String text;
  final double fontSize;
  final double curveHeight;
  final double rotationAmount;
  final double characterSpacing;

  @override
  Widget build(BuildContext context) {
    final centre = (text.length - 1) / 2;

    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: SizedBox(
          width: double.infinity,
          height: 42,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(text.length, (index) {
                  final distanceFromCentre = index - centre;
                  final normalisedDistance = centre == 0
                      ? 0.0
                      : distanceFromCentre / centre;

                  final verticalOffset =
                      curveHeight * normalisedDistance * normalisedDistance;

                  final rotation = normalisedDistance * rotationAmount;

                  return Transform.translate(
                    offset: Offset(0, verticalOffset),
                    child: Transform.rotate(
                      angle: rotation,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: characterSpacing,
                        ),
                        child: Text(
                          text[index],
                          style: TextStyle(
                            color: AppColours.ink,
                            fontSize: fontSize,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
