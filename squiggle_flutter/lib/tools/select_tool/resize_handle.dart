import 'dart:ui';

import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

class ResizeHandle {
  ResizeHandle({
    required List<Node> nodes,
    required this.handle,
    required this.geometry,
  }) : nodes = List.unmodifiable(nodes);

  final List<Node> nodes;
  final SelectionResizeHandle handle;
  final Rect geometry;
}
