import 'dart:ui';

import 'package:squiggle_flutter/models/node.dart';

enum NodeAlignment {
  left,
  centerHorizontal,
  right,
  top,
  centerVertical,
  bottom,
}

enum NodeDistribution { horizontal, vertical }

/// How far to move each of [bounds] to align it within their union.
List<Offset> alignmentDeltas(List<Rect> bounds, NodeAlignment alignment) {
  if (bounds.length < 2) return [for (final _ in bounds) Offset.zero];
  final union = bounds.reduce((a, b) => a.expandToInclude(b));
  return [
    for (final rect in bounds)
      switch (alignment) {
        NodeAlignment.left => Offset(union.left - rect.left, 0),
        NodeAlignment.right => Offset(union.right - rect.right, 0),
        NodeAlignment.top => Offset(0, union.top - rect.top),
        NodeAlignment.bottom => Offset(0, union.bottom - rect.bottom),
        NodeAlignment.centerHorizontal => Offset(
          union.center.dx - rect.center.dx,
          0,
        ),
        NodeAlignment.centerVertical => Offset(
          0,
          union.center.dy - rect.center.dy,
        ),
      },
  ];
}

/// How far to move each of [bounds] to space them evenly between the
/// outermost two.
List<Offset> distributionDeltas(
  List<Rect> bounds,
  NodeDistribution distribution,
) {
  final deltas = [for (final _ in bounds) Offset.zero];
  if (bounds.length < 3) return deltas;

  final horizontal = distribution == NodeDistribution.horizontal;
  double start(Rect rect) => horizontal ? rect.left : rect.top;
  double end(Rect rect) => horizontal ? rect.right : rect.bottom;
  double extent(Rect rect) => horizontal ? rect.width : rect.height;

  final order = [for (var i = 0; i < bounds.length; i++) i]
    ..sort((a, b) => start(bounds[a]).compareTo(start(bounds[b])));
  final span = end(bounds[order.last]) - start(bounds[order.first]);
  final occupied = bounds.fold<double>(0, (sum, rect) => sum + extent(rect));
  final gap = (span - occupied) / (bounds.length - 1);

  var current = start(bounds[order.first]);
  for (final index in order) {
    final shift = current - start(bounds[index]);
    deltas[index] = horizontal ? Offset(shift, 0) : Offset(0, shift);
    current += extent(bounds[index]) + gap;
  }
  return deltas;
}

/// Moves the combined bounds to [targetCenter], preserving relative positions.
/// Their IDs remain unchanged.
void centerNodesAt(List<Node> nodes, Offset targetCenter) {
  if (nodes.isEmpty) return;

  final delta = targetCenter - Node.boundsOf(nodes).center;
  for (final node in nodes) {
    node.origin += delta;
  }
}
