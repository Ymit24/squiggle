import 'dart:ui';

import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_policy.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

class ResizeHandleUtil {
  static ResizeHandle? hitTest(
    List<Node> nodes,
    Offset worldPoint,
    Camera camera,
  ) {
    final resizeHandles = getResizeHandles(nodes, camera);
    final screenPoint = camera.worldToScreen(worldPoint);
    for (final handle in resizeHandles) {
      if (handle.geometry.contains(screenPoint)) {
        return handle;
      }
    }
    return null;
  }

  static List<ResizeHandle> getResizeHandles(List<Node> nodes, Camera camera) {
    const kSelectionBoxPadding = 8.0;
    const kSelectionHandleHitSize = 20.0;

    final screenBounds = camera.worldToScreenBounds(
      Node.localBoundsOfNodes(nodes),
    );
    final inflated = screenBounds.inflate(kSelectionBoxPadding / camera.zoom);
    final half = kSelectionHandleHitSize / 2;
    const cornerSize = Size.square(kSelectionHandleHitSize);
    final horizontalSize = Size(inflated.width, kSelectionHandleHitSize);
    final verticalSize = Size(kSelectionHandleHitSize, inflated.height);

    final handles = <(SelectionResizeHandle, Offset, Size)>[
      (
        SelectionResizeHandle.topLeft,
        inflated.topLeft - Offset(half, half),
        cornerSize,
      ),
      (SelectionResizeHandle.top, inflated.topCenter, horizontalSize),
      (
        SelectionResizeHandle.topRight,
        inflated.topRight + Offset(half, -half),
        cornerSize,
      ),
      (SelectionResizeHandle.right, inflated.centerRight, verticalSize),
      (
        SelectionResizeHandle.bottomRight,
        inflated.bottomRight + Offset(half, half),
        cornerSize,
      ),
      (SelectionResizeHandle.bottom, inflated.bottomCenter, horizontalSize),
      (
        SelectionResizeHandle.bottomLeft,
        inflated.bottomLeft + Offset(-half, half),
        cornerSize,
      ),
      (SelectionResizeHandle.left, inflated.centerLeft, verticalSize),
    ];

    return handles.where((entry) => _isOffered(nodes, entry.$1)).map((entry) {
      final (handle, center, size) = entry;
      return ResizeHandle(
        nodes: nodes,
        handle: handle,
        geometry: Rect.fromCenter(
          center: center,
          width: size.width,
          height: size.height,
        ),
      );
    }).toList();
  }

  static bool _isOffered(List<Node> nodes, SelectionResizeHandle handle) =>
      nodes.any((node) => ResizePolicy.of(node).verticalSides) ||
      (handle != SelectionResizeHandle.top &&
          handle != SelectionResizeHandle.bottom);
}
