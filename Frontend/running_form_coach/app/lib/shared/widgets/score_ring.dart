import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Implements the interface's score-ring SVG pattern (hero card + result card):
/// a `viewBox="0 0 100 100"` circle rotated -90deg, animating
/// `stroke-dashoffset` over `.6s ease`. `viewBoxRadius`/`viewBoxStrokeWidth`
/// are the raw SVG numbers from the interface (40/8 for the hero card, 42/8 for
/// the result card) — this widget scales them to [size] the same way the
/// browser scales the 100x100 viewBox to the container's CSS size.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    required this.size,
    required this.score,
    required this.ringColor,
    this.viewBoxRadius = 40,
    this.viewBoxStrokeWidth = 8,
    this.trackColor = const Color(0xFFEEF2FF),
    this.child,
    super.key,
  });

  final double size;
  final int score;
  final Color ringColor;
  final double viewBoxRadius;
  final double viewBoxStrokeWidth;
  final Color trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: score / 100),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            builder: (context, value, _) {
              return CustomPaint(
                size: Size(size, size),
                painter: _ScoreRingPainter(
                  progress: value,
                  viewBoxRadius: viewBoxRadius,
                  viewBoxStrokeWidth: viewBoxStrokeWidth,
                  trackColor: trackColor,
                  ringColor: ringColor,
                ),
              );
            },
          ),
          ?child,
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  _ScoreRingPainter({
    required this.progress,
    required this.viewBoxRadius,
    required this.viewBoxStrokeWidth,
    required this.trackColor,
    required this.ringColor,
  });

  final double progress;
  final double viewBoxRadius;
  final double viewBoxStrokeWidth;
  final Color trackColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = viewBoxRadius * scale;
    final strokeWidth = viewBoxStrokeWidth * scale;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, 2 * math.pi, false, trackPaint);

    final valuePaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    // -90deg start (the interface: `transform: rotate(-90deg)`), clockwise sweep.
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, valuePaint);
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.ringColor != ringColor || oldDelegate.trackColor != trackColor;
  }
}
