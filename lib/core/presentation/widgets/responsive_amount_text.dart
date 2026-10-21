import 'package:flutter/material.dart';

class ResponsiveAmountText extends StatelessWidget {
  const ResponsiveAmountText({
    required this.amount,
    this.style,
    this.maximumWidth = 160,
    this.alignment = Alignment.centerRight,
    super.key,
  });

  final String amount;
  final TextStyle? style;
  final double maximumWidth;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maximumWidth),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(amount, maxLines: 1, style: style),
      ),
    );
  }
}
