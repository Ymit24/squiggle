import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/services/duplicate_nodes.dart';

import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/translate_state.dart';

/// Alt-drag: puts the dragged units back and drags copies of them instead.
class DuplicateState extends SelectInteractionState {
  DuplicateState({
    required super.parent,
    required this._start,
    required this._units,
    required this._originsAtDragStart,
    required this._selectionAlreadyMoved,
  });

  final Offset _start;
  final List<NodeId> _units;
  final Map<NodeId, Offset> _originsAtDragStart;
  final bool _selectionAlreadyMoved;

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {
    final totalMotion = constrainedMoveDelta(
      _start,
      worldPosition,
      constrainToAxis: isShiftPressed,
    );
    final document = context.document;
    final copies = duplicateUnits(
      document: document,
      ids: _units,
      transaction: context.history.active,
    );
    context.selection.setSelection(copies);

    for (final MapEntry(key: id, value: origin)
        in _originsAtDragStart.entries) {
      document.requireNodeById(id).origin = origin;
    }

    final clones = copies.expand(document.nodesIn).toList();
    final state = TranslateState(
      parent: parent,
      start: _start,
      selectedNodes: clones,
      initialOrigins: {
        for (final node in clones)
          node.id: _selectionAlreadyMoved
              ? node.origin - totalMotion
              : node.origin,
      },
      hasDuplicated: true,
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
}
