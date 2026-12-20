import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';

import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/duplicate_state.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/translate_state.dart';

/// Pressed on a node: selects [target] (the node or a group around it) and
/// becomes a drag once the pointer moves.
class ClickNodeState extends SelectInteractionState {
  ClickNodeState({
    required super.parent,
    required this._start,
    required this._target,
    required this._scope,
    required this.isShiftPressed,
  });

  final Offset _start;
  final NodeId _target;
  final NodeId? _scope;
  final bool isShiftPressed;
  late bool _wasSelected;

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    return EditorCursor.grabbing;
  }

  @override
  void onEnter(EditorContext context) {
    final selection = context.selection;
    _wasSelected = selection.isNodeSelected(_target);
    if (_wasSelected) return;

    selection.enterGroup(_scope);
    if (isShiftPressed) {
      selection.selectNode(_target);
    } else {
      selection.setSelection([_target]);
    }
  }

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    final selection = ResolvedSelection.of(context);
    if (selection.isEmpty) return;
    parent.beginTransaction(
      context,
      modifiers.alt ? 'Duplicate selection' : 'Move selection',
      selection.nodes,
    );
    final state = modifiers.alt
        ? DuplicateState(
            parent: parent,
            start: _start,
            units: selection.units,
            originsAtDragStart: {
              for (final node in selection.nodes) node.id: node.origin,
            },
            selectionAlreadyMoved: false,
          )
        : TranslateState(
            parent: parent,
            selectedNodes: selection.nodes,
            start: _start,
          );
    parent.transition(state, context);
    state.onPointerMove(context, worldPosition, camera, modifiers: modifiers);
  }

  @override
  void onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    if (modifiers.shift) {
      if (_wasSelected) {
        context.selection.deselectNode(_target);
      }
    } else {
      context.selection
        ..enterGroup(_scope)
        ..setSelection([_target]);
    }
    parent.transition(IdleInteractionState(parent: parent), context);
  }
}
