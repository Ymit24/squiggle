import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/brush_preview_tool.dart';
import 'package:squiggle_flutter/tools/drawing_tool.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/tool.dart';

class CreateFeatureTool extends Tool implements DrawingTool, BrushPreviewTool {
  CreateFeatureTool({required this.kind}) : _state = const _Idle();

  factory CreateFeatureTool.rect() =>
      CreateFeatureTool(kind: FeatureKindRectangle());

  factory CreateFeatureTool.circle() =>
      CreateFeatureTool(kind: FeatureKindCircle());

  final FeatureKind kind;

  _CreateState _state;
  @override
  FeatureKind createDrawingKind() => kind.clone();

  @override
  void refreshBrushPreview(EditorContext context) {
    if (_state case _Dragging(:final feature)) {
      final freshKind = createDrawingKind();
      context.brushes.active.applyTo(freshKind);
      feature.kind = freshKind;
    }
  }

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) => EditorCursor.crosshair;

  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository, {
    required Brightness brightness,
  }) {
    if (_state case _Dragging(:final feature)) {
      feature.paint(canvas, imageRepository, brightness: brightness);
    }
  }

  @override
  void deactivate(EditorContext context) => cancelInteraction(context);

  @override
  void cancelInteraction(EditorContext context) {
    _state = const _Idle();
  }

  @override
  bool onPointerDown(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) => true;

  @override
  bool onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    switch (_state) {
      case _Idle():
        final bounds = isAltPressed
            ? Rect.fromCenter(center: worldPosition, width: 1, height: 1)
            : Rect.fromLTWH(worldPosition.dx, worldPosition.dy, 1, 1);
        _state = _Dragging(
          start: worldPosition,
          feature: _buildFeature(context, bounds),
        );
      case _Dragging(:final start, :final feature):
        feature.setBounds(
          _boundsFromDrag(
            start,
            worldPosition,
            isShiftPressed: isShiftPressed,
            isAltPressed: isAltPressed,
          ),
        );
    }
    return true;
  }

  @override
  bool onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    if (_state case _Dragging(:final feature)) {
      context.history.run('Create feature', (transaction) {
        transaction.add(feature);
      });
      context.selectCreatedFeature(feature);
      _state = const _Idle();
      context.resetToSelectTool();
    }
    return true;
  }

  Feature _buildFeature(EditorContext context, Rect bounds) {
    final styledKind = kind.clone();
    context.brushes.active.applyTo(styledKind);
    return Feature(origin: bounds.topLeft, size: bounds.size, kind: styledKind);
  }

  Rect _boundsFromDrag(
    Offset start,
    Offset end, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    if (isAltPressed && isShiftPressed) {
      return squareCenterRectFromPoints(start, end);
    }
    if (isAltPressed) {
      return centerRectFromPoints(start, end);
    }
    if (isShiftPressed) {
      return squareRectFromPoints(start, end);
    }
    return Rect.fromPoints(start, end);
  }
}

sealed class _CreateState {
  const _CreateState();
}

final class _Idle extends _CreateState {
  const _Idle();
}

final class _Dragging extends _CreateState {
  const _Dragging({required this.start, required this.feature});

  final Offset start;
  final Feature feature;
}
