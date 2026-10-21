import 'package:flutter/material.dart';

/// Tiny trend line of a KPI tile (`lc` + `spark()`): the values scaled to the box, 2 px round stroke.
class CodSparkline extends StatelessWidget {
  const CodSparkline({super.key, required this.values, required this.color, this.width = 64, this.height = 20});

  final List<num> values;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(width, height), painter: _SparklinePainter(values, color)),
  );
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.values, this.color);

  final List<num> values;
  final Color color;

  /// The prototype draws on a 100 × 28 viewBox, stretched to the box.
  static const _w = 100.0;
  static const _h = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    final range = hi == lo ? 1 : hi - lo;
    final path = Path();
    for (final (i, v) in values.indexed) {
      final x = i * _w / (values.length - 1) * size.width / _w;
      final y = (_h - 2 - (v - lo) / range * (_h - 4)) * size.height / _h;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) => old.color != color || !_same(old.values, values);

  static bool _same(List<num> a, List<num> b) => a.length == b.length && Iterable.generate(a.length).every((i) => a[i] == b[i]);
}
