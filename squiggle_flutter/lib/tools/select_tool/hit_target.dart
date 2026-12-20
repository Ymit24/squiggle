import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';

import 'package:squiggle_flutter/tools/select_tool/polyline_handle.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle.dart';

class HitTarget {}

class CanvasTarget extends HitTarget {}

/// A node under the pointer and what clicking it selects: [target] is the
/// node itself or a group around it, chosen within group [scope].
class NodeTarget extends HitTarget {
  NodeTarget({required this.node, required this.target, required this.scope});
  final Node node;
  final NodeId target;
  final NodeId? scope;
}

class ResizeHandleTarget extends HitTarget {
  ResizeHandleTarget({required this.handle});
  final ResizeHandle handle;
}

/// The handle that turns the selection [nodes].
class RotationHandleTarget extends HitTarget {
  RotationHandleTarget({required List<Node> nodes})
    : nodes = List.unmodifiable(nodes);
  final List<Node> nodes;
}

class PolylineHandleTarget extends HitTarget {
  PolylineHandleTarget({required this.handle});
  final PolylineHandle handle;
}
