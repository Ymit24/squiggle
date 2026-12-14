import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';

import 'package:squiggle_flutter/tools/select_tool/box_selection_state.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';

class ClickCanvasState extends SelectInteractionState {
  ClickCanvasState({required super.parent, required this._start});

  final Offset _start;

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    final state = BoxSelectionState(
      parent: parent,
      start: _start,
      isShift: isShiftPressed,
    );
    parent.transition(state, context);
    state.onPointerMove(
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
    if (!isShiftPressed) {
      context.selection
        ..setSelection([])
        ..enterGroup(null);
    }
    parent.transition(IdleInteractionState(parent: parent), context);
  }
}
