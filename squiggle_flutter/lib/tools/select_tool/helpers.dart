import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/select_tool/hit_target.dart';
import 'package:squiggle_flutter/tools/select_tool/polyline_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

HitTarget getTargetUnderCursor(EditorContext context, Offset worldPosition) {
  final selectedNodes = [
    for (final id in context.selection.selectedNodeIds)
      context.document.requireNodeById(id),
  ];
  if (selectedNodes.length == 1) {
    final polyHandle = PolylineHandleUtil.hitTest(
      selectedNodes.single,
      worldPosition,
      context.camera,
    );
    if (polyHandle != null) {
      return PolylineHandleTarget(handle: polyHandle);
    }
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
    return NodeTarget(node: nodeUnderCursor);
  }

  return CanvasTarget();
}

EditorCursor cursorForResizeHandle(SelectionResizeHandle handle) {
  return switch (handle) {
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
