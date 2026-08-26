import 'package:flutter/material.dart';

/// Implements the interface's hand-rolled `buildLineChartSVG(values, opts)`
/// (script section, ~line 2180). Single series only — per the project's
/// dataviz convention, no legend is needed since the card title already
/// names what's plotted.
class LineChart extends StatelessWidget {
  const LineChart({
    required this.values,
    this.color = const Color(0xFF4F46E5),
    Color? endColor,
    this.showFill = true,
    super.key,
  }) : endColor = endColor ?? color;

  final List<num> values;
  final Color color;
  final Color endColor;
  final bool showFill;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return CustomPaint(
      size: Size.infinite,
      painter: _LineChartPainter(
        values: values,
        color: color,
        endColor: endColor,
        showFill: showFill,
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.color,
    required this.endColor,
    required this.showFill,
  });

  final List<num> values;
  final Color color;
  final Color endColor;
  final bool showFill;

  static const _padTop = 10.0;
  static const _padBottom = 10.0;
  static const _padX = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    var min = values.first.toDouble();
    var max = min;
    for (final value in values.skip(1)) {
      final current = value.toDouble();
      if (current < min) min = current;
      if (current > max) max = current;
    }
    if (min == max) {
      min -= 1;
      max += 1;
    }
    final range = max - min;
    final innerW = w - _padX * 2;
    final innerH = h - _padTop - _padBottom;
    final n = values.length;

    final points = <Offset>[
      for (var i = 0; i < n; i++)
        Offset(
          _padX + (n == 1 ? innerW / 2 : (i / (n - 1)) * innerW),
          _padTop + innerH - ((values[i] - min) / range) * innerH,
        ),
    ];

    // Baseline
    final baselineY = _padTop + innerH;
    canvas.drawLine(
      Offset(_padX, baselineY),
      Offset(w - _padX, baselineY),
      Paint()
        ..color = const Color(0xFFEAEFF2)
        ..strokeWidth = 1,
    );

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }

    if (showFill) {
      final areaPath = Path()..moveTo(points.first.dx, baselineY);
      for (final p in points) {
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath.lineTo(points.last.dx, baselineY);
      areaPath.close();
      canvas.drawPath(areaPath, Paint()..color = color.withValues(alpha: 0.1));
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < points.length; i++) {
      final isLast = i == points.length - 1;
      final r = isLast ? 4.5 : 2.5;
      final dotColor = isLast ? endColor : color;
      if (isLast) {
        canvas.drawCircle(points[i], r, Paint()..color = dotColor);
        canvas.drawCircle(
          points[i],
          r,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        canvas.drawCircle(points[i], r, Paint()..color = dotColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.endColor != endColor ||
        oldDelegate.showFill != showFill;
  }
}
