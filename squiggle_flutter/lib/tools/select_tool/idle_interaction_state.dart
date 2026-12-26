import 'package:flutter/services.dart';
import 'package:squiggle_flutter/editor/click_target.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/editor/text_edit_model.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';

import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/click_canvas_state.dart';
import 'package:squiggle_flutter/tools/select_tool/click_node_state.dart';
import 'package:squiggle_flutter/tools/select_tool/drag_polyline_handle_state.dart';
import 'package:squiggle_flutter/tools/select_tool/helpers.dart';
import 'package:squiggle_flutter/tools/select_tool/hit_target.dart';
import 'package:squiggle_flutter/tools/select_tool/interaction_state.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_state.dart';
import 'package:squiggle_flutter/tools/select_tool/rotate_state.dart';

class IdleInteractionState extends SelectInteractionState {
  IdleInteractionState({required super.parent});

  @override
  EditorCursor resolveCursor(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    return switch (getTargetUnderCursor(context, worldPosition)) {
      ResizeHandleTarget(handle: final handle) => cursorForResizeHandle(
        handle.handle,
        rotation: Node.frameOf(handle.nodes).rotation,
      ),
      RotationHandleTarget() => EditorCursor.grab,
      PolylineHandleTarget() => EditorCursor.grab,
      NodeTarget() => EditorCursor.grab,
      CanvasTarget() => EditorCursor.basic,
      _ => EditorCursor.basic,
    };
  }

  @override
  void onPointerHover(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    final target = getTargetUnderCursor(
      context,
      worldPosition,
      deep: modifiers.command,
    );
    parent.setHovered(context, target is NodeTarget ? target.target : null);
  }

  @override
  void onPointerDown(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required PointerModifiers modifiers,
  }) {
    parent.setHovered(context, null);
    final target = getTargetUnderCursor(
      context,
      worldPosition,
      deep: modifiers.command,
    );
    switch (target) {
      case ResizeHandleTarget(handle: var handle):
        parent.transition(
          ResizeState(
            parent: parent,
            handle: handle,
            pointerDownWorld: worldPosition,
          ),
          context,
        );
      case RotationHandleTarget(:final nodes):
        parent.transition(
          RotateState(
            parent: parent,
            nodes: nodes,
            pointerDownWorld: worldPosition,
          ),
          context,
        );
      case PolylineHandleTarget(handle: var handle):
        parent.transition(
          DragPolylineHandleState(parent: parent, handle: handle),
          context,
        );
      case NodeTarget(:final target, :final scope):
        parent.transition(
          ClickNodeState(
            parent: parent,
            start: worldPosition,
            target: target,
            scope: scope,
            isShiftPressed: modifiers.shift,
          ),
          context,
        );
      case CanvasTarget():
        parent.transition(
          ClickCanvasState(parent: parent, start: worldPosition),
          context,
        );
    }
  }

  /// Double-clicking a group enters it and selects the member under the
  /// pointer; double-clicking a label edits it.
  @override
  void onDoubleClick(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {
    final target = getTargetUnderCursor(context, worldPosition);
    switch (target) {
      case NodeTarget(:final node, :final target)
          when context.document.groupById(target) != null:
        context.selection.enterGroup(target);
        context.selection.setSelection([clickTarget(context, node).target]);
      case NodeTarget(node: final Feature feature, :final target)
          when target == feature.id && feature.kind is LabelCapable:
        context.selection.setSelection([feature.id]);
        context.startTextEdit(EditTextEditSession.forFeature(feature));
      case CanvasTarget():
        context.startCreateText(worldPosition);
    }
  }

  @override
  bool onKeyEvent(EditorContext context, KeyDownEvent event) {
    if (context.selection.isEmpty) {
      return false;
    }

    switch (event.logicalKey) {
      case LogicalKeyboardKey.delete:
      case LogicalKeyboardKey.backspace:
        context.deleteSelection();
        return true;
      case LogicalKeyboardKey.keyG:
        final keyboard = HardwareKeyboard.instance;
        if (!keyboard.isControlPressed && !keyboard.isMetaPressed) return false;
        if (keyboard.isShiftPressed) {
          ungroupSelectedNodes(context);
        } else {
          groupSelectedNodes(context);
        }
        return true;
      default:
        return false;
    }
  }
}
