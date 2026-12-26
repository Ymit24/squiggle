import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';

import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/duplicate_state.dart';
import 'package:squiggle_flutter/tools/select_tool/helpers.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';

class TranslateState extends SelectInteractionState {
  TranslateState({
    required super.parent,
    required this._start,
    required this.selectedNodes,
    this._hasDuplicated = false,
  });

  final Offset _start;
  final List<Node> selectedNodes;
  final bool _hasDuplicated;

  /// The nodes as they were before the drag. Every move restores them first,
  /// so nodes that also follow others cannot drift.
  late final List<data.Node> _snapshots;

  @override
  void onEnter(EditorContext context) {
    detachDraggedSelection(context);
    _snapshots = [for (final node in selectedNodes) node.toDataModel()];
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
    if (modifiers.alt && !_hasDuplicated) {
      // Put everything back and start over as a duplicating drag.
      parent.cancelInteraction(context);
      final state = DuplicateState(parent: parent, start: _start);
      parent.transition(state, context);
      state.onPointerMove(context, worldPosition, camera, modifiers: modifiers);
      return;
    }

    final totalMotion = constrainedMoveDelta(
      _start,
      worldPosition,
      constrainToAxis: modifiers.shift,
    );
    for (final (index, node) in selectedNodes.indexed) {
      node
        ..restoreFromDataModel(_snapshots[index])
        ..origin += totalMotion;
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
}
