import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class ReportChartSegment {
  const ReportChartSegment({required this.value, required this.colour});

  final double value;
  final Color colour;
}

class ReportDoughnutChart extends StatelessWidget {
  const ReportDoughnutChart({
    required this.segments,
    required this.centreTitle,
    required this.centreValue,
    super.key,
  });

  final List<ReportChartSegment> segments;
  final String centreTitle;
  final String centreValue;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(150),
            painter: _DoughnutChartPainter(segments: segments),
          ),
          SizedBox(
            width: 76,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centreTitle,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColours.ink,
                    fontSize: 15,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                ResponsiveAmountText(
                  amount: centreValue,
                  maximumWidth: 76,
                  alignment: Alignment.center,
                  style: const TextStyle(
                    color: AppColours.ink, 
                    fontSize: 13, 
                    letterSpacing: 0.3
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoughnutChartPainter extends CustomPainter {
  const _DoughnutChartPainter({required this.segments});

  final List<ReportChartSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final strokeWidth = radius * 0.42;
    final chartRadius = radius - strokeWidth / 2;

    final total = segments.fold<double>(
      0,
      (sum, segment) => sum + segment.value,
    );

    final backgroundPaint = Paint()
      ..color = AppColours.progressTrack
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(centre, chartRadius, backgroundPaint);

    if (total <= 0) {
      return;
    }

    var startAngle = -math.pi / 2;

    for (final segment in segments) {
      if (segment.value <= 0) {
        continue;
      }

      final sweepAngle = segment.value / total * math.pi * 2;

      final segmentPaint = Paint()
        ..color = segment.colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: chartRadius),
        startAngle,
        sweepAngle,
        false,
        segmentPaint,
      );

      startAngle += sweepAngle;
    }

    final outlinePaint = Paint()
      ..color = AppColours.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(centre, radius, outlinePaint);
    canvas.drawCircle(centre, radius - strokeWidth, outlinePaint);
  }

  @override
  bool shouldRepaint(_DoughnutChartPainter oldDelegate) {
    return oldDelegate.segments != segments;
  }
}

class ReportMonthlyBar {
  const ReportMonthlyBar({
    required this.label,
    required this.value,
    required this.highlighted,
  });

  final String label;
  final double value;
  final bool highlighted;
}

class ReportBarChart extends StatelessWidget {
  const ReportBarChart({
    required this.bars,
    required this.onBarSelected,
    super.key,
  });

  final List<ReportMonthlyBar> bars;
  final ValueChanged<int> onBarSelected;

  @override
  Widget build(BuildContext context) {
    final highestValue = bars.fold<double>(
      0,
      (highest, bar) => math.max(highest, bar.value),
    );

    return SizedBox(
      height: 135,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(bars.length, (index) {
          final bar = bars[index];
          final proportion = highestValue <= 0
              ? 0.0
              : (bar.value / highestValue).clamp(0.0, 1.0);

          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onBarSelected(index + 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: proportion,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 4),
                            decoration: BoxDecoration(
                              color: bar.highlighted
                                  ? AppColours.chartAmber
                                  : AppColours.paleYellow,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      bar.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColours.ink,
                        fontSize: 14,
                        fontWeight: bar.highlighted
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
