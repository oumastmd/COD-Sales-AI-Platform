import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/stats.dart';
import '../../theme/cod_tokens.dart';

/// The conversations and the orders of each day as two lines over two guide lines (`lc` in a 300 × 120 box stretched to
/// the width): both are scaled to the busiest day of the 30, so the 7-day view is not stretched to fill the box.
class StatsLines extends StatelessWidget {
  const StatsLines({super.key, required this.shown, required this.all, required this.semanticLabel});

  /// The days drawn.
  final List<DayStats> shown;

  /// The 30 days, which set the scale.
  final List<DayStats> all;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: 180,
          width: double.infinity,
          child: CustomPaint(painter: _LinesPainter(shown, all, c.chart1, c.chart2, c.border)),
        ),
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter(this.shown, this.all, this.conversationsColor, this.ordersColor, this.guideColor);

  final List<DayStats> shown;
  final List<DayStats> all;
  final Color conversationsColor;
  final Color ordersColor;
  final Color guideColor;

  static const _w = 300.0;
  static const _h = 120.0;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / _w;
    final sy = size.height / _h;
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    for (final y in [119.5, 60.0]) {
      canvas.drawLine(Offset(0, y * sy), Offset(size.width, y * sy), stroke(guideColor));
    }
    final tallest = all.fold(0, (most, d) => math.max(most, math.max(d.conversations, d.orders))).toDouble();
    void line(int Function(DayStats d) pick, Color color) {
      if (shown.length < 2) return;
      final path = Path();
      for (final (i, day) in shown.indexed) {
        final x = i * _w / (shown.length - 1) * sx;
        final y = (118 - pick(day) / tallest * 110) * sy;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, stroke(color));
    }

    line((d) => d.conversations, conversationsColor);
    line((d) => d.orders, ordersColor);
  }

  @override
  bool shouldRepaint(_LinesPainter old) => old.shown != shown || old.all != all || old.conversationsColor != conversationsColor;
}
