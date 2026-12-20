import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/brush_preview_tool.dart';
import 'package:squiggle_flutter/tools/create_line_tool/idle_state.dart';
import 'package:squiggle_flutter/tools/drawing_tool.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/interaction_state.dart';
import 'package:squiggle_flutter/tools/line_end_snapper.dart';
import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/tool.dart';

class CreateLineTool extends Tool implements DrawingTool, BrushPreviewTool {
  late InteractionState<CreateLineTool> _activeInteractionState = IdleState(
    parent: this,
  );
  Feature? _previewFeature;

  /// Snaps the line's ends onto shapes and highlights them while drawing.
  final LineEndSnapper ends = LineEndSnapper();

  @override
  FeatureKind createDrawingKind() => FeatureKindPolyline([]);

  @override
  void refreshBrushPreview(EditorContext context) {
    final feature = _previewFeature;
    if (feature == null) return;

    final previous = feature.kind as FeatureKindPolyline;
    final freshKind = FeatureKindPolyline(
      previous.localPoints,
      isClosed: previous.isClosed,
    );
    context.brushes.active.applyTo(freshKind);
    feature.kind = freshKind;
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
    ImageRepository imageRepository,
  ) {
    _previewFeature?.paint(canvas, imageRepository);
    ends.paint(canvas, camera);
  }

  void transition(
    InteractionState<CreateLineTool> state,
    EditorContext context,
  ) {
    _activeInteractionState = state;
    state.onEnter(context);
  }

  @override
  void deactivate(EditorContext context) => cancelInteraction(context);

  @override
  void cancelInteraction(EditorContext context) {
    _reset();
  }

  @override
  bool onPointerDown(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    ends.placeFreely = modifiers.command;
    _activeInteractionState.onPointerDown(
      context,
      worldPosition,
      camera,
      modifiers: modifiers,
    );
    return true;
  }

  @override
  bool onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    ends.placeFreely = modifiers.command;
    _activeInteractionState.onPointerMove(
      context,
      worldPosition,
      camera,
      modifiers: modifiers,
    );
    return true;
  }

  @override
  bool onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    ends.placeFreely = modifiers.command;
    _activeInteractionState.onPointerUp(
      context,
      worldPosition,
      camera,
      modifiers: modifiers,
    );
    return true;
  }

  @override
  bool onDoubleClick(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    _activeInteractionState.onDoubleClick(context, worldPosition, camera);
    return true;
  }

  @override
  bool onPointerHover(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    ends.placeFreely = modifiers.command;
    _activeInteractionState.onPointerHover(
      context,
      worldPosition,
      camera,
      modifiers: modifiers,
    );
    return true;
  }

  @override
  void onPointerExit(EditorContext context) {
    ends.clear();
    context.notifyOverlayChanged();
  }

  @override
  bool onKeyEvent(EditorContext context, KeyDownEvent event) {
    return _activeInteractionState.onKeyEvent(context, event);
  }

  Offset constrainedPoint(
    Offset origin,
    Offset point, {
    required bool isShiftPressed,
  }) => isShiftPressed ? snapPointTo45DegreeAngle(origin, point) : point;

  void finish(
    EditorContext context,
    List<Offset> points, {
    bool isClosed = false,
  }) {
    if (points.length >= 2) {
      updatePreview(context, points, isClosed: isClosed);
      final feature = _previewFeature!;
      ends.bind(feature.kind as FeatureKindPolyline);
      context.history.run('Create feature', (transaction) {
        transaction.add(feature);
      });
      context.selectCreatedFeature(feature);
    }
    _reset();
    context.resetToSelectTool();
  }

  void updatePreview(
    EditorContext context,
    List<Offset> worldPoints, {
    bool isClosed = false,
  }) {
    final points = ends.snap(context, worldPoints, isClosed: isClosed);
    final feature = _previewFeature ??= _buildFeature(context, points);
    // Closing changes the bounds padding, so set it before the geometry.
    (feature.kind as FeatureKindPolyline)
      ..isClosed = isClosed
      ..setGeometry(
        feature,
        origin: points.first,
        localPoints: localPointsFromWorld(points, points.first),
      );
  }

  void _reset() {
    _activeInteractionState = IdleState(parent: this);
    _previewFeature = null;
    ends.clear();
  }

  Feature _buildFeature(EditorContext context, List<Offset> worldPoints) {
    final origin = worldPoints.first;
    final localPoints = localPointsFromWorld(worldPoints, origin);
    final kind = FeatureKindPolyline(localPoints);
    context.brushes.active.applyTo(kind);
    return Feature(origin: origin, size: Size.zero, kind: kind);
  }
}
