import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/formatters.dart';

/// CUSTOM COMPONENT #1 - circular budget gauge drawn with [CustomPainter].
///
/// * green  : spent <= 80 % of budget
/// * amber  : 80 % - 100 %
/// * red    : over budget
/// The arc animates smoothly whenever [spent] or [budget] changes.
class BudgetRing extends StatelessWidget {
  const BudgetRing({
    super.key,
    required this.spent,
    required this.budget,
    this.size = 140,
    this.strokeWidth = 14,
  });

  final double spent;
  final double budget;
  final double size;
  final double strokeWidth;

  double get ratio => budget <= 0 ? 0 : spent / budget;

  Color _colorFor(ColorScheme s) {
    if (ratio > 1) return s.error;
    if (ratio > 0.8) return Colors.amber.shade700;
    return s.primary;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: 'Budget used: ${(ratio * 100).round()} percent',
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: ratio.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _RingPainter(
                progress: value,
                track: scheme.surfaceContainerHighest,
                color: _colorFor(scheme),
                strokeWidth: strokeWidth,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      budget <= 0 ? '--' : '${(ratio * 100).round()}%',
                      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text('of budget', style: text.bodySmall),
                    const SizedBox(height: 2),
                    Text(Fmt.money(spent), style: text.labelSmall),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color track;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = track;
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
