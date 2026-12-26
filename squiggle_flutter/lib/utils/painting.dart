import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_colors.dart';

/// Paints those of [nodes] that reach into the world-space [area], in order.
void paintNodesIn(
  Canvas canvas,
  Rect area,
  Iterable<Node> nodes,
  ImageRepository images,
  Brightness brightness,
) {
  for (final node in nodes) {
    if (!node.worldBounds().overlaps(area)) continue;
    node.paint(canvas, images, brightness: brightness);
  }
}

/// Paints a dashed rectangle in world space with screen-constant styling.
void paintDashedRect(Canvas canvas, Rect bounds, Camera camera) {
  const dashLength = 8.0;
  const gapLength = 4.0;
  final worldDashLength = camera.screenLengthToWorldLength(dashLength);
  final worldGapLength = camera.screenLengthToWorldLength(gapLength);
  final paint = Paint()
    ..color = SquiggleColors.accent
    ..style = PaintingStyle.stroke
    ..strokeWidth = camera.screenLengthToWorldLength(1.5);

  void drawDashedLine(Offset start, Offset end) {
    final delta = end - start;
    final length = delta.distance;
    if (length == 0) return;
    final direction = delta / length;
    var drawn = 0.0;
    var drawing = true;
    while (drawn < length) {
      final segment = drawing ? worldDashLength : worldGapLength;
      final next = (drawn + segment).clamp(0.0, length);
      if (drawing) {
        canvas.drawLine(
          start + direction * drawn,
          start + direction * next,
          paint,
        );
      }
      drawn = next;
      drawing = !drawing;
    }
  }

  drawDashedLine(bounds.topLeft, bounds.topRight);
  drawDashedLine(bounds.topRight, bounds.bottomRight);
  drawDashedLine(bounds.bottomRight, bounds.bottomLeft);
  drawDashedLine(bounds.bottomLeft, bounds.topLeft);
}
