import 'package:flutter/material.dart';
import 'package:squiggle_flutter/models/stroke_type.dart';
import 'package:squiggle_flutter/painting/stroke_painter.dart';

/// A short sample line drawn in [type].
class StrokeTypePreview extends StatelessWidget {
  const StrokeTypePreview({super.key, required this.type, required this.color});

  final StrokeType type;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(18, 12),
    painter: _StrokeTypePreviewPainter(type: type, color: color),
  );
}

class _StrokeTypePreviewPainter extends CustomPainter {
  const _StrokeTypePreviewPainter({required this.type, required this.color});

  final StrokeType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintStroke(
    canvas,
    Path()
      ..moveTo(1, size.height / 2)
      ..lineTo(size.width - 1, size.height / 2),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round,
    type,
  );

  @override
  bool shouldRepaint(covariant _StrokeTypePreviewPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
