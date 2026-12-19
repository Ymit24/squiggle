import 'dart:ui';

import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

/// Screen distance from the selection box's top edge to the rotation handle.
const kRotationHandleOffset = 28.0;

/// Screen radius within which a press grabs the rotation handle.
const kRotationHandleHitRadius = 10.0;

/// Where the rotation handle sits and whether the pointer is on it.
///
/// The handle hangs off the top edge of the selection frame, so it turns with
/// the frame and stays a constant screen distance away at every zoom level.
abstract final class RotationHandleUtil {
  /// The world position of the handle for a selection framed by [frame].
  static Offset position(RotatedRect frame, Camera camera) {
    final rect = frame.rect;
    final lift = camera.screenLengthToWorldLength(
      kSelectionBoxPadding + kRotationHandleOffset,
    );
    return frame.toWorld(Offset(rect.center.dx, rect.top - lift));
  }

  static bool hitTest(List<Node> nodes, Offset worldPoint, Camera camera) {
    if (nodes.isEmpty) return false;
    final handle = position(Node.frameOf(nodes), camera);
    final radius = camera.screenLengthToWorldLength(kRotationHandleHitRadius);
    return (worldPoint - handle).distance <= radius;
  }
}
