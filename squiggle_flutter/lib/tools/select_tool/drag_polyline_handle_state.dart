import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/models/node_binding.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/bind_target.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';

import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/polyline_handle.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_painter.dart';

class DragPolylineHandleState extends SelectInteractionState {
  DragPolylineHandleState({required super.parent, required this._handle});

  final PolylineHandle _handle;

  /// What the dragged end currently binds to.
  Feature? _bindTarget;

  @override
  void onEnter(EditorContext context) {
    parent.beginTransaction(context, 'Move point', [_handle.feature]);
  }

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    return EditorCursor.grabbing;
  }

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    final kind = _handle.feature.kind as FeatureKindPolyline;
    final target = _targetPosition(
      kind,
      worldPosition,
      isShiftPressed: modifiers.shift,
    );
    _bindDraggedEnd(context, kind, target, placeFreely: modifiers.command);
    kind.setPoint(_handle.feature, _handle.pointIndex, target);
  }

  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository,
  ) {
    if (_bindTarget case final target?) {
      SelectionPainter.paintHighlight(canvas, camera, target.frame());
    }
  }

  @override
  void onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    parent.transition(IdleInteractionState(parent: parent), context);
  }

  Offset _targetPosition(
    FeatureKindPolyline kind,
    Offset worldPosition, {
    required bool isShiftPressed,
  }) {
    if (!isShiftPressed) return worldPosition;

    final points = kind.vertices(_handle.feature);
    final origin = _snapOrigin(points, worldPosition);
    return snapPointTo45DegreeAngle(origin, worldPosition);
  }

  Offset _snapOrigin(List<Offset> points, Offset fallback) {
    if (_handle.pointIndex > 0) return points[_handle.pointIndex - 1];
    if (points.length > 1) return points[1];
    return fallback;
  }

  /// Ends bind to whatever they are dropped on; interior points and the
  /// vertices of closed shapes never bind.
  void _bindDraggedEnd(
    EditorContext context,
    FeatureKindPolyline kind,
    Offset worldPosition, {
    required bool placeFreely,
  }) {
    final isStart = _handle.pointIndex == 0;
    final isEnd = _handle.pointIndex == kind.localPoints.length - 1;
    if (kind.isClosed || isStart == isEnd) return;

    final otherEnd = isStart ? kind.endBinding : kind.startBinding;
    final target = placeFreely
        ? null
        : bindTargetAt(context, worldPosition, exclude: otherEnd?.targetId);
    final binding = target == null ? null : NodeBinding(target.id);
    if (isStart) {
      kind.startBinding = binding;
    } else {
      kind.endBinding = binding;
    }
    _bindTarget = target;
  }
}
