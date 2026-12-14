import 'dart:math' as math;
import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/select_tool/helpers.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_policy.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

class ResizeState extends SelectInteractionState {
  ResizeState({
    required super.parent,
    required this._handle,
    required Offset pointerDownWorld,
  }) : _frame = Node.frameOf(_handle.nodes),
       _resizeOffset =
           Node.frameOf(_handle.nodes).toLocal(pointerDownWorld) -
           _referenceFor(_handle.handle, Node.frameOf(_handle.nodes).rect);

  final ResizeHandle _handle;

  /// The selection's frame when the drag began. A lone node resizes in its
  /// own rotated frame; anything else in the axis-aligned union of its bounds.
  final RotatedRect _frame;

  /// Pointer position within [_frame] relative to the handle's reference point.
  final Offset _resizeOffset;
  late final Rect _initialBounds = _frame.rect;
  late final List<Rect> _initialWorldBounds = [
    for (final node in _handle.nodes) node.worldBounds(),
  ];
  late final List<Rect> _initialLocalBounds = [
    for (final node in _handle.nodes) node.bounds(),
  ];
  late final ResizePolicy _policy = switch (_handle.nodes) {
    [final node] => ResizePolicy.of(node),
    final nodes => ResizePolicy(
      lockCornerAspect: nodes.any(
        (node) => ResizePolicy.of(node).lockCornerAspect,
      ),
    ),
  };

  /// The nodes as they were before the drag. Every move restores them first,
  /// so a resize is always computed from the initial state and cannot
  /// compound.
  late final List<data.Node> _snapshots;

  bool get _movesLeft => _handle.handle.movesLeft;
  bool get _movesRight => _handle.handle.movesRight;
  bool get _movesTop => _handle.handle.movesTop;
  bool get _movesBottom => _handle.handle.movesBottom;

  @override
  void onEnter(EditorContext context) {
    _snapshots = [for (final node in _handle.nodes) node.toDataModel()];
    parent.beginTransaction(context, 'Resize', _handle.nodes);
  }

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    return cursorForResizeHandle(_handle.handle, rotation: _frame.rotation);
  }

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    _applyResize(
      getNewBounds(
        _frame.toLocal(worldPosition) - _resizeOffset,
        lockAspectRatio:
            isShiftPressed ||
            (_policy.lockCornerAspect && _handle.handle.isCorner),
        symmetric: isAltPressed,
      ),
    );
  }

  Rect getNewBounds(
    Offset worldPosition, {
    bool lockAspectRatio = false,
    bool symmetric = false,
  }) {
    if (symmetric) {
      return _symmetricBounds(worldPosition, lockAspectRatio);
    }
    return _asymmetricBounds(worldPosition, lockAspectRatio);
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

  /// Scales every selected node's initial bounds into [newBounds] so the
  /// selection resizes as one, without grouping the nodes.
  void _applyResize(Rect newBounds) {
    final scaleX = _initialBounds.width == 0
        ? 1.0
        : newBounds.width / _initialBounds.width;
    final scaleY = _initialBounds.height == 0
        ? 1.0
        : newBounds.height / _initialBounds.height;
    for (final (index, node) in _handle.nodes.indexed) {
      node.restoreFromDataModel(_snapshots[index]);
      if (_handle.nodes.length == 1) {
        // The new bounds are in the frame the drag began in, so edges that
        // did not move there stay put on screen.
        node.editFrame(() => node.resize(newBounds));
      } else if (node.rotation == 0) {
        node.resize(
          _scaledBounds(_initialWorldBounds[index], newBounds, scaleX, scaleY),
        );
      } else {
        _resizeRotated(node, index, newBounds, scaleX, scaleY);
      }
    }
  }

  /// A rotated node cannot take the shear of an uneven scale, so it scales
  /// along its own axes by the stretch the selection applies in those
  /// directions, and its center follows the scaled selection.
  void _resizeRotated(
    Node node,
    int index,
    Rect newBounds,
    double scaleX,
    double scaleY,
  ) {
    final cos = math.cos(node.rotation);
    final sin = math.sin(node.rotation);
    final local = _initialLocalBounds[index];
    node.resize(
      Rect.fromCenter(
        center: local.center,
        width:
            local.width *
            math.sqrt(math.pow(scaleX * cos, 2) + math.pow(scaleY * sin, 2)),
        height:
            local.height *
            math.sqrt(math.pow(scaleX * sin, 2) + math.pow(scaleY * cos, 2)),
      ),
    );
    final scaled = _scaledBounds(
      _initialWorldBounds[index],
      newBounds,
      scaleX,
      scaleY,
    );
    node.origin += scaled.center - node.center();
  }

  Rect _scaledBounds(
    Rect bounds,
    Rect newBounds,
    double scaleX,
    double scaleY,
  ) {
    return Rect.fromLTRB(
      newBounds.left + (bounds.left - _initialBounds.left) * scaleX,
      newBounds.top + (bounds.top - _initialBounds.top) * scaleY,
      newBounds.left + (bounds.right - _initialBounds.left) * scaleX,
      newBounds.top + (bounds.bottom - _initialBounds.top) * scaleY,
    );
  }

  Rect _symmetricBounds(Offset worldPosition, bool lockAspectRatio) {
    final center = _initialBounds.center;
    if (lockAspectRatio) {
      return symmetricRectWithAspectRatio(
        center,
        worldPosition,
        _initialBounds.width / _initialBounds.height,
        resizeHorizontal: _movesLeft || _movesRight,
        resizeVertical: _movesTop || _movesBottom,
      );
    }

    if (_handle.handle.isCorner) {
      return Rect.fromCenter(
        center: center,
        width: (worldPosition.dx - center.dx).abs() * 2,
        height: (worldPosition.dy - center.dy).abs() * 2,
      );
    }
    return switch (_handle.handle) {
      SelectionResizeHandle.top ||
      SelectionResizeHandle.bottom => Rect.fromCenter(
        center: center,
        width: _initialBounds.width,
        height: (worldPosition.dy - center.dy).abs() * 2,
      ),
      _ => Rect.fromCenter(
        center: center,
        width: (worldPosition.dx - center.dx).abs() * 2,
        height: _initialBounds.height,
      ),
    };
  }

  Rect _asymmetricBounds(Offset worldPosition, bool lockAspectRatio) {
    if (lockAspectRatio) {
      return _aspectLockedAsymmetricBounds(worldPosition);
    }
    return Rect.fromPoints(
      Offset(
        _movesLeft ? worldPosition.dx : _initialBounds.left,
        _movesTop ? worldPosition.dy : _initialBounds.top,
      ),
      Offset(
        _movesRight ? worldPosition.dx : _initialBounds.right,
        _movesBottom ? worldPosition.dy : _initialBounds.bottom,
      ),
    );
  }

  Rect _aspectLockedAsymmetricBounds(Offset worldPosition) {
    final ratio = _initialBounds.width / _initialBounds.height;
    return switch (_handle.handle) {
      SelectionResizeHandle.topLeft => rectFromAnchorWithAspectRatio(
        _initialBounds.bottomRight,
        worldPosition,
        ratio,
      ),
      SelectionResizeHandle.topRight => rectFromAnchorWithAspectRatio(
        _initialBounds.bottomLeft,
        worldPosition,
        ratio,
      ),
      SelectionResizeHandle.bottomRight => rectFromAnchorWithAspectRatio(
        _initialBounds.topLeft,
        worldPosition,
        ratio,
      ),
      SelectionResizeHandle.bottomLeft => rectFromAnchorWithAspectRatio(
        _initialBounds.topRight,
        worldPosition,
        ratio,
      ),
      SelectionResizeHandle.top ||
      SelectionResizeHandle.right ||
      SelectionResizeHandle.bottom ||
      SelectionResizeHandle.left => edgeResizeWithAspectRatio(
        _initialBounds,
        worldPosition,
        resizeTop: _movesTop,
        resizeBottom: _movesBottom,
        resizeLeft: _movesLeft,
        resizeRight: _movesRight,
        aspectRatio: ratio,
      ),
    };
  }

  static Offset _referenceFor(SelectionResizeHandle handle, Rect bounds) {
    return switch (handle) {
      SelectionResizeHandle.topLeft ||
      SelectionResizeHandle.top ||
      SelectionResizeHandle.left => bounds.topLeft,
      SelectionResizeHandle.topRight => bounds.topRight,
      SelectionResizeHandle.right ||
      SelectionResizeHandle.bottomRight ||
      SelectionResizeHandle.bottom => bounds.bottomRight,
      SelectionResizeHandle.bottomLeft => bounds.bottomLeft,
    };
  }
}
