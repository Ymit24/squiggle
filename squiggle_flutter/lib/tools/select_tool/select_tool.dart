import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_painter.dart';
import 'package:squiggle_flutter/tools/tool.dart';

const kSelectionBoxPadding = 8.0;
const kSelectionHandleHitSize = 20.0;
const kSelectionHandlePaintSize = 12.0;
const kDoubleClickInterval = Duration(milliseconds: 300);

class SelectTool extends Tool {
  late SelectInteractionState _activeInteractionState = IdleInteractionState(
    parent: this,
  );

  bool _hasTransaction = false;

  /// The unit a click would select, outlined while the pointer is over it.
  NodeId? hoveredId;

  @override
  bool get isInteracting => _activeInteractionState is! IdleInteractionState;

  void beginTransaction(EditorContext context, String label, List<Node> nodes) {
    context.history.begin(label);
    _hasTransaction = true;
    context.history.active.watch(nodes);
  }

  void setHovered(EditorContext context, NodeId? id) {
    if (hoveredId == id) return;
    hoveredId = id;
    context.notifyOverlayChanged();
  }

  @override
  void cancelInteraction(EditorContext context) {
    _activeInteractionState = IdleInteractionState(parent: this);
    if (_hasTransaction) {
      context.history.cancel();
      _hasTransaction = false;

      context.refreshSelection();
    }
  }

  @override
  bool onKeyEvent(EditorContext context, KeyDownEvent event) {
    return _activeInteractionState.onKeyEvent(context, event);
  }

  void transition(SelectInteractionState state, EditorContext context) {
    _activeInteractionState = state;
    _activeInteractionState.onEnter(context);
  }

  @override
  void deactivate(EditorContext context) {
    cancelInteraction(context);
    hoveredId = null;
    context.selection
      ..clearSelection()
      ..enterGroup(null);
  }

  @override
  void onPointerExit(EditorContext context) => setHovered(context, null);

  @override
  void onPointerHover(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    _activeInteractionState.onPointerHover(
      context,
      worldPosition,
      camera,
      isShiftPressed: isShiftPressed,
      isAltPressed: isAltPressed,
    );
  }

  @override
  void onPointerDown(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    _activeInteractionState.onPointerDown(
      context,
      worldPosition,
      camera,
      isShiftPressed: isShiftPressed,
      isAltPressed: isAltPressed,
    );
  }

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    _activeInteractionState.onPointerMove(
      context,
      worldPosition,
      camera,
      isShiftPressed: isShiftPressed,
      isAltPressed: isAltPressed,
    );
  }

  @override
  void onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    _activeInteractionState.onPointerUp(
      context,
      worldPosition,
      camera,
      isShiftPressed: isShiftPressed,
      isAltPressed: isAltPressed,
    );
    if (_hasTransaction) {
      context.history.commit();
      _hasTransaction = false;
    }
  }

  @override
  void onDoubleClick(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    _activeInteractionState.onDoubleClick(context, worldPosition, camera);
  }

  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository,
    Brightness brightness,
  ) {
    _activeInteractionState.paint(canvas, camera, context, imageRepository);

    SelectionPainter.paintSelection(
      canvas,
      camera,
      context,
      hoveredId: hoveredId,
    );
  }

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    return _activeInteractionState.resolveCursor(
      context,
      worldPosition,
      camera,
    );
  }
}
