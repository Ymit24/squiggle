import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/services/duplicate_nodes.dart';

import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/translate_state.dart';

/// Alt-drag: leaves the selected units in place and drags copies of them.
class DuplicateState extends SelectInteractionState {
  DuplicateState({required super.parent, required this._start});

  final Offset _start;

  @override
  void onEnter(EditorContext context) =>
      parent.beginTransaction(context, 'Duplicate selection', const []);

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    final copies = duplicateUnits(
      document: context.document,
      ids: ResolvedSelection.of(context).units,
      transaction: context.history.active,
    );
    context.selection.setSelection(copies);

    final state = TranslateState(
      parent: parent,
      start: _start,
      selectedNodes: ResolvedSelection.of(context).nodes,
      hasDuplicated: true,
    );
    parent.transition(state, context);
    state.onPointerMove(context, worldPosition, camera, modifiers: modifiers);
  }
}
