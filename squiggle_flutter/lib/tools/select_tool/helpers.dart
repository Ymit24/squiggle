import 'dart:math' as math;
import 'dart:ui';

import 'package:squiggle_flutter/editor/click_target.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/select_tool/hit_target.dart';
import 'package:squiggle_flutter/tools/select_tool/polyline_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/rotation_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

/// Detaches selected nodes from the nodes they follow but are not dragged with,
/// such as an arrow pulled off its shapes. Nodes dragged along inside a group
/// stay attached.
void detachDraggedSelection(EditorContext context) {
  final selection = ResolvedSelection.of(context);
  final dragged = {for (final node in selection.nodes) node.id};
  for (final id in selection.units) {
    context.document
        .nodeById(id)
        ?.remapReferences((target) => dragged.contains(target) ? target : null);
  }
}

/// What the pointer is over. With [deep] (Ctrl/Cmd held), nodes inside
/// groups are targeted directly.
HitTarget getTargetUnderCursor(
  EditorContext context,
  Offset worldPosition, {
  bool deep = false,
}) {
  final selection = ResolvedSelection.of(context);
  final selectedNodes = selection.nodes;
  if (selection.singleNode case final node?) {
    final polyHandle = PolylineHandleUtil.hitTest(
      node,
      worldPosition,
      context.camera,
    );
    if (polyHandle != null) {
      return PolylineHandleTarget(handle: polyHandle);
    }
  }
  if (RotationHandleUtil.hitTest(
    selectedNodes,
    worldPosition,
    context.camera,
  )) {
    return RotationHandleTarget(nodes: selectedNodes);
  }
  if (selectedNodes.isNotEmpty) {
    final handle = ResizeHandleUtil.hitTest(
      selectedNodes,
      worldPosition,
      context.camera,
    );
    if (handle != null) {
      return ResizeHandleTarget(handle: handle);
    }
  }

  final nodeUnderCursor = context.document.nodeAtPoint(worldPosition);
  if (nodeUnderCursor != null) {
    final (:target, :scope) = clickTarget(context, nodeUnderCursor, deep: deep);
    return NodeTarget(node: nodeUnderCursor, target: target, scope: scope);
  }

  return CanvasTarget();
}

/// The cursor pointing the way [handle] faces once turned by [rotation].
EditorCursor cursorForResizeHandle(
  SelectionResizeHandle handle, {
  double rotation = 0,
}) {
  // The handles are declared clockwise, an eighth of a turn apart.
  const handles = SelectionResizeHandle.values;
  final steps = (rotation / (math.pi / 4)).round();
  return switch (handles[(handle.index + steps) % handles.length]) {
    SelectionResizeHandle.topLeft => EditorCursor.resizeUpLeft,
    SelectionResizeHandle.top => EditorCursor.resizeUp,
    SelectionResizeHandle.topRight => EditorCursor.resizeUpRight,
    SelectionResizeHandle.right => EditorCursor.resizeRight,
    SelectionResizeHandle.bottomRight => EditorCursor.resizeDownRight,
    SelectionResizeHandle.bottom => EditorCursor.resizeDown,
    SelectionResizeHandle.bottomLeft => EditorCursor.resizeDownLeft,
    SelectionResizeHandle.left => EditorCursor.resizeLeft,
  };
}
