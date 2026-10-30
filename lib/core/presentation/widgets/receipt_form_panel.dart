import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';

class ReceiptFormPanel extends StatelessWidget {
  const ReceiptFormPanel({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(12, 23, 12, 30),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _ReceiptFormPanelPainter(),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _ReceiptFormPanelPainter extends CustomPainter {
  const _ReceiptFormPanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = _createPath(size);

    canvas.drawShadow(path, const Color(0x40000000), 4, false);

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColours.paleYellow
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColours.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  Path _createPath(Size size) {
    const radius = 19.0;
    const scallopWidth = 22.0;
    const scallopDepth = 7.0;

    final bottom = size.height - scallopDepth;
    final path = Path()
      ..moveTo(radius, 0)
      ..lineTo(size.width - radius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, radius)
      ..lineTo(size.width, bottom);

    double x = size.width;

    while (x > 0) {
      final nextX = (x - scallopWidth).clamp(0.0, size.width);

      path.quadraticBezierTo(x - ((x - nextX) / 2), size.height, nextX, bottom);

      x = nextX;
    }

    path
      ..lineTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..close();

    return path;
  }

  @override
  bool shouldRepaint(_ReceiptFormPanelPainter oldDelegate) {
    return false;
  }
}
