import 'package:flutter/material.dart' show Colors;
import 'package:flutter/painting.dart';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/theme/squiggle_colors.dart';
import 'package:squiggle_flutter/utils/painting.dart';

/// Paints the visual affordances used by selection tools.
///
/// The canvas is expected to already have the document's world transform
/// applied. Screen-sized values are converted to world units before painting
/// so handles remain a constant size at every zoom level.
abstract final class SelectionPainter {
  static const boxPadding = 8.0;
  static const handleSize = 12.0;

  /// Paints selection boxes and any handles associated with the selection.
  static void paintSelection(
    Canvas canvas,
    Camera camera,
    EditorContext context,
  ) {
    paintSelectedFeatureBoxes(canvas, camera, context);
    paintSelectedPolylineHandles(canvas, camera, context);
  }

  static void paintSelectedFeatureBoxes(
    Canvas canvas,
    Camera camera,
    EditorContext context,
  ) {
    final showResizeHandles = context.selection.selectedNodeIds.length == 1;
    for (final featureId in context.selection.selectedNodeIds) {
      // The inline text editor is the frame while a feature's text is edited.
      if (context.textEdit.isEditing(featureId)) continue;
      final node = context.document.requireNodeById(featureId);
      paintSelectionBox(
        canvas,
        camera,
        node.localBounds(),
        showResizeHandles: showResizeHandles,
      );
    }
  }

  static void paintSelectedPolylineHandles(
    Canvas canvas,
    Camera camera,
    EditorContext context,
  ) {
    if (context.selection.selectedNodeIds.length != 1) return;

    final selectedId = context.selection.selectedNodeIds.single;
    final node = context.document.requireNodeById(selectedId);
    if (node is! Feature || node.kind is! FeatureKindPolyline) return;

    final kind = node.kind as FeatureKindPolyline;
    for (final point in worldPoints(node.origin, kind.localPoints)) {
      paintVertexHandle(canvas, camera, point);
    }
  }

  static void paintSelectionBox(
    Canvas canvas,
    Camera camera,
    Rect worldBounds, {
    bool showResizeHandles = true,
  }) {
    final inflatedBounds = worldBounds.inflate(boxPadding);
    final worldHandleSize = camera.screenLengthToWorldLength(handleSize);
    final halfWorldHandleSize = worldHandleSize / 2;

    canvas.drawRect(
      inflatedBounds,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = camera.screenLengthToWorldLength(2),
    );
    if (!showResizeHandles) return;

    for (final center in [
      inflatedBounds.topLeft - Offset(halfWorldHandleSize, halfWorldHandleSize),
      inflatedBounds.topRight +
          Offset(halfWorldHandleSize, -halfWorldHandleSize),
      inflatedBounds.bottomLeft +
          Offset(-halfWorldHandleSize, halfWorldHandleSize),
      inflatedBounds.bottomRight +
          Offset(halfWorldHandleSize, halfWorldHandleSize),
    ]) {
      _paintSquareHandleAtWorldCenter(canvas, camera, center, worldHandleSize);
    }
  }

  static void paintVertexHandle(
    Canvas canvas,
    Camera camera,
    Offset worldPoint,
  ) {
    _paintCircleHandleAtWorldCenter(canvas, camera, worldPoint);
  }

  static void paintMarquee(Canvas canvas, Rect worldBounds) {
    canvas.drawRect(
      worldBounds,
      Paint()
        ..color = SquiggleColors.selectionFill
        ..style = PaintingStyle.fill,
    );
    paintDashedRect(canvas, worldBounds);
  }

  static void _paintSquareHandleAtWorldCenter(
    Canvas canvas,
    Camera camera,
    Offset center,
    double worldHandleSize,
  ) {
    final handleRect = Rect.fromCenter(
      center: center,
      width: worldHandleSize,
      height: worldHandleSize,
    );
    canvas.drawRect(
      handleRect,
      Paint()
        ..color = SquiggleColors.base
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      handleRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = camera.screenLengthToWorldLength(2),
    );
  }

  /// Paints a compact pill below [worldBounds] showing `W × H` during resize.
  static void paintResizeSizeBadge(
    Canvas canvas,
    Camera camera,
    Rect worldBounds,
  ) {
    final inflatedBounds = worldBounds.inflate(boxPadding);
    final label = '${worldBounds.width.round()} × ${worldBounds.height.round()}';
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: SquiggleColors.base,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const horizontalPadding = 8.0;
    const verticalPadding = 4.0;
    const topGap = 8.0;
    const cornerRadius = 4.0;

    final badgeWidth = textPainter.width + horizontalPadding * 2;
    final badgeHeight = textPainter.height + verticalPadding * 2;

    canvas.save();
    canvas.translate(inflatedBounds.center.dx, inflatedBounds.bottom);
    canvas.scale(1 / camera.zoom);

    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-badgeWidth / 2, topGap, badgeWidth, badgeHeight),
      const Radius.circular(cornerRadius),
    );
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..color = SquiggleColors.accent
        ..style = PaintingStyle.fill,
    );
    textPainter.paint(
      canvas,
      Offset(-textPainter.width / 2, topGap + verticalPadding),
    );
    canvas.restore();
  }

  static void _paintCircleHandleAtWorldCenter(
    Canvas canvas,
    Camera camera,
    Offset center,
  ) {
    final radius = camera.screenLengthToWorldLength(handleSize / 2);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = SquiggleColors.base
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = SquiggleColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = camera.screenLengthToWorldLength(2),
    );
  }
}
