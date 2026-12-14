import 'dart:math' as math;
import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/painting/text_painter.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_colors.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';

/// Rotation increment, in radians, applied while Shift is held.
const kRotationSnapIncrement = math.pi / 12;

/// Turns the selection about the center of its frame.
class RotateState extends SelectInteractionState {
  RotateState({
    required super.parent,
    required List<Node> nodes,
    required Offset pointerDownWorld,
  }) : _nodes = List.unmodifiable(nodes),
       _pivot = Node.frameOf(nodes).center,
       _startAngle = _angleFrom(Node.frameOf(nodes).center, pointerDownWorld),
       _current = pointerDownWorld;

  final List<Node> _nodes;
  final Offset _pivot;
  final double _startAngle;
  Offset _current;
  double _delta = 0;

  /// The nodes as they were before the drag. Every move restores them first,
  /// so a rotation is always computed from the initial state and cannot
  /// compound.
  late final List<data.Node> _snapshots;

  /// A lone node snaps to absolute angles; several turn by whole increments.
  late final double _reference = _nodes.length == 1
      ? _nodes.single.rotation
      : 0;

  @override
  void onEnter(EditorContext context) {
    _snapshots = [for (final node in _nodes) node.toDataModel()];
    parent.beginTransaction(context, 'Rotate', _nodes);
  }

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) => EditorCursor.grabbing;

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    _current = worldPosition;
    final turned = _reference + _angleFrom(_pivot, worldPosition) - _startAngle;
    final target = isShiftPressed
        ? (turned / kRotationSnapIncrement).round() * kRotationSnapIncrement
        : turned;
    _delta = target - _reference;
    for (final (index, node) in _nodes.indexed) {
      node
        ..restoreFromDataModel(_snapshots[index])
        ..rotateAround(_pivot, _delta);
    }
  }

  @override
  void onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    parent.transition(IdleInteractionState(parent: parent), context);
  }

  /// Shows the resulting angle beside the pointer, so snapping is visible.
  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository,
  ) {
    final degrees = (normalizeAngle(_reference + _delta) * 180 / math.pi)
        .round();
    final size = camera.screenLengthToWorldLength(12);
    final badge = Rect.fromCenter(
      center: _current - Offset(0, camera.screenLengthToWorldLength(28)),
      width: size * 4,
      height: size * 1.8,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(badge, Radius.circular(size * 0.5)),
      Paint()..color = SquiggleColors.base,
    );
    paintText(
      canvas,
      '$degrees°',
      badge,
      fontSize: size,
      fillColor: const Color(0xFFFFFFFF),
    );
  }

  static double _angleFrom(Offset pivot, Offset point) =>
      math.atan2(point.dy - pivot.dy, point.dx - pivot.dx);
}
