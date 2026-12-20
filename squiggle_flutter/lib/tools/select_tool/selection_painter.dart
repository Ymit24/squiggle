import 'dart:ui';

import 'package:flutter/material.dart' show Colors;

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/theme/squiggle_colors.dart';
import 'package:squiggle_flutter/tools/select_tool/rotation_handle_util.dart';
import 'package:squiggle_flutter/utils/painting.dart';

/// Paints the visual affordances used by selection tools.
///
/// The canvas is expected to already have the document's world transform
/// applied. Screen-sized values are converted to world units before painting
/// so handles remain a constant size at every zoom level.
abstract final class SelectionPainter {
  static const boxPadding = 8.0;
  static const handleSize = 12.0;

  /// Paints the entered group's bounds, the hovered unit, selection boxes,
  /// and any handles associated with the selection.
  static void paintSelection(
    Canvas canvas,
    Camera camera,
    EditorContext context, {
    NodeId? hoveredId,
  }) {
    final selection = ResolvedSelection.of(context);
    if (selection.enteredGroup case final group?) {
      final frame = context.document.frameOf(group.id);
      _paintTurned(
        canvas,
        frame,
        () => paintDashedRect(
          canvas,
          frame.rect.inflate(camera.screenLengthToWorldLength(boxPadding)),
          camera,
        ),
      );
    }
    if (hoveredId != null &&
        context.document.contains(hoveredId) &&
        !selection.units.contains(hoveredId)) {
      // Padded like the selection box: a node's bounds are its stroke-free
      // envelope, so an unpadded outline lets the stroke escape.
      final frame = context.document.frameOf(hoveredId);
      paintUnitOutline(
        canvas,
        camera,
        frame.rect.inflate(camera.screenLengthToWorldLength(boxPadding)),
        rotation: frame.rotation,
      );
    }
    paintSelectedFeatureBoxes(canvas, camera, context, selection);
    paintSelectedPolylineHandles(canvas, camera, selection);
  }

  static void paintSelectedFeatureBoxes(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ResolvedSelection selection,
  ) {
    final units = selection.units;
    if (units.length > 1) {
      // Each unit is outlined, and one box around the whole selection lets it
      // be resized as one without grouping it.
      for (final nodes in selection.nodesPerUnit) {
        final frame = Node.frameOf(nodes);
        paintUnitOutline(canvas, camera, frame.rect, rotation: frame.rotation);
      }
      paintSelectionBox(canvas, camera, selection.bounds);
      return;
    }
    // The inline text editor is the frame while a feature's text is edited.
    if (units.isEmpty || context.textEdit.isEditing(units.single)) return;
    final frame = selection.frame;
    paintSelectionBox(canvas, camera, frame.rect, rotation: frame.rotation);
  }

  static void paintSelectedPolylineHandles(
    Canvas canvas,
    Camera camera,
    ResolvedSelection selection,
  ) {
    final node = selection.singleNode;
    if (node is! Feature || node.kind is! FeatureKindPolyline) return;

    final kind = node.kind as FeatureKindPolyline;
    for (final point in kind.vertices(node)) {
      paintVertexHandle(canvas, camera, point);
    }
  }

  /// A thin outline around a unit that is hovered or part of a selection.
  static void paintUnitOutline(
    Canvas canvas,
    Camera camera,
    Rect worldBounds, {
    double rotation = 0,
  }) {
    _paintTurned(
      canvas,
      RotatedRect(worldBounds, rotation),
      () => canvas.drawRect(
        worldBounds,
        Paint()
          ..color = SquiggleColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = camera.screenLengthToWorldLength(1.5),
      ),
    );
  }

  /// Boxes [worldBounds] turned by [rotation] about its center, with resize
  /// handles on its corners and a rotation handle above its top edge.
  static void paintSelectionBox(
    Canvas canvas,
    Camera camera,
    Rect worldBounds, {
    double rotation = 0,
  }) {
    final frame = RotatedRect(worldBounds, rotation);
    final inflatedBounds = worldBounds.inflate(
      camera.screenLengthToWorldLength(boxPadding),
    );
    final worldHandleSize = camera.screenLengthToWorldLength(handleSize);
    final rotationHandle = RotationHandleUtil.position(
      RotatedRect(worldBounds, 0),
      camera,
    );

    _paintTurned(canvas, frame, () {
      canvas.drawRect(
        inflatedBounds,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = camera.screenLengthToWorldLength(2),
      );
      canvas.drawLine(
        inflatedBounds.topCenter,
        rotationHandle,
        Paint()
          ..color = Colors.white
          ..strokeWidth = camera.screenLengthToWorldLength(2),
      );
      for (final center in [
        inflatedBounds.topLeft,
        inflatedBounds.topRight,
        inflatedBounds.bottomLeft,
        inflatedBounds.bottomRight,
      ]) {
        _paintSquareHandleAtWorldCenter(
          canvas,
          camera,
          center,
          worldHandleSize,
        );
      }
      _paintCircleHandleAtWorldCenter(canvas, camera, rotationHandle);
    });
  }

  static void paintVertexHandle(
    Canvas canvas,
    Camera camera,
    Offset worldPoint,
  ) {
    _paintCircleHandleAtWorldCenter(canvas, camera, worldPoint);
  }

  static void paintMarquee(Canvas canvas, Camera camera, Rect worldBounds) {
    canvas.drawRect(
      worldBounds,
      Paint()
        ..color = SquiggleColors.selectionFill
        ..style = PaintingStyle.fill,
    );
    paintDashedRect(canvas, worldBounds, camera);
  }

  /// Runs [paint] with the canvas turned to [frame], so geometry given in the
  /// unrotated frame lands where the frame is drawn.
  static void _paintTurned(
    Canvas canvas,
    RotatedRect frame,
    VoidCallback paint,
  ) {
    if (frame.rotation == 0) return paint();
    final center = frame.center;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(frame.rotation)
      ..translate(-center.dx, -center.dy);
    paint();
    canvas.restore();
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
