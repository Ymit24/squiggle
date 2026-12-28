import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/idle_interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_painter.dart';

class BoxSelectionState extends SelectInteractionState {
  BoxSelectionState({
    required super.parent,
    required this._start,
    required this.isShift,
  }) {
    _current = _start;
  }

  final Offset _start;
  late Offset _current;
  final bool isShift;

  @override
  void onEnter(EditorContext context) {
    if (isShift) {
      return;
    }
    context.selection.setSelection([]);
  }

  @override
  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    _current = worldPosition;

    final selectionBounds = Rect.fromPoints(_start, _current);
    final document = context.document;
    // Units inside the entered group, or on the canvas.
    final scope = ResolvedSelection.of(context).enteredGroup?.id;
    final selectedNodeIds = document
        .membersOf(scope)
        .where(
          (id) => document
              .nodesIn(id)
              .any((node) => node.intersectsRect(selectionBounds)),
        )
        .toList();

    if (modifiers.shift) {
      for (final id in selectedNodeIds) {
        context.selection.selectNode(id);
      }
    } else {
      context.selection.setSelection(selectedNodeIds);
    }
  }

  @override
  void onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    // A marquee that caught nothing is a click-out: leave the entered group
    // rather than stranding the user inside it with nothing selected.
    if (context.selection.isEmpty) context.selection.enterGroup(null);
    parent.transition(IdleInteractionState(parent: parent), context);
  }

  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository,
  ) {
    final screenBounds = Rect.fromPoints(
      camera.worldToScreen(_start),
      camera.worldToScreen(_current),
    );
    final worldBounds = camera.screenToWorldBounds(screenBounds);
    SelectionPainter.paintMarquee(canvas, camera, worldBounds);
  }
}
