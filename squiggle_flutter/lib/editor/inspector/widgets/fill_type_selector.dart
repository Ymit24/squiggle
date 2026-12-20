import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/fill_type.dart';
import 'package:squiggle_flutter/painting/fill_painter.dart';

class FillTypeSelector extends StatelessWidget {
  const FillTypeSelector({
    super.key,
    required this.activeType,
    required this.isMixed,
    required this.onTypeSelected,
  });

  final FillType? activeType;
  final bool isMixed;
  final ValueChanged<FillType> onTypeSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: FillType.values,
    active: isMixed ? null : activeType,
    tooltipFor: (type) => switch (type) {
      FillType.solid => 'Solid',
      FillType.lines => 'Lines',
      FillType.crosshatch => 'Crosshatch',
    },
    onSelected: onTypeSelected,
    builder: (type, color) => CustomPaint(
      size: const Size.square(14),
      painter: _FillTypePreviewPainter(type: type, color: color),
    ),
  );
}

class _FillTypePreviewPainter extends CustomPainter {
  const _FillTypePreviewPainter({required this.type, required this.color});

  final FillType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      const Radius.circular(2),
    );
    paintFill(
      canvas,
      Path()..addRRect(box),
      Paint()..color = color,
      type,
      spacing: 4,
      lineWidth: 1,
    );
    canvas.drawRRect(
      box,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _FillTypePreviewPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
