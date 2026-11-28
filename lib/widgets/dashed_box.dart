import 'package:flutter/material.dart';

import '../theme/calm_theme.dart';

/// Caja de borde discontinuo que se puede tocar.
class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = CalmRadius.card,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback onTap;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedPainter(radius),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(0.75),
        Radius.circular(radius),
      ));
    final paint = Paint()
      ..color = const Color(0xFFB9CDF2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 11) {
        canvas.drawPath(metric.extractPath(start, start + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.radius != radius;
}
