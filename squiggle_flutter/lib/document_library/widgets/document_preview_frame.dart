import 'dart:math' as math;
import 'dart:ui';

import 'package:squiggle_flutter/models/node.dart';

/// How a document's nodes are fitted into, and drawn within, a thumbnail.
///
/// Cost grows with the number of nodes given, so pass a preview snapshot (see
/// `previewOf`) rather than a whole document.
class DocumentPreviewFrame {
  DocumentPreviewFrame._({
    required this.scale,
    required this.offset,
    required this.nodes,
    required this.markers,
  });

  /// Fits [nodes] into [size]; [nodes] must not be empty.
  factory DocumentPreviewFrame.fit(List<Node> nodes, Size size) {
    final content = _contentBounds(nodes);
    final scale = _fitScale(content, size);
    final detailed = <Node>[];
    final markers = <Rect>[];
    for (final node in nodes) {
      final bounds = node.bounds();
      if (scale >= _legibleScale ||
          bounds.longestSide * scale >= _minDetailExtent) {
        detailed.add(node);
      } else {
        markers.add(_marker(bounds, scale));
      }
    }
    return DocumentPreviewFrame._(
      scale: scale,
      offset: size.center(Offset.zero) - content.center * scale,
      nodes: detailed,
      markers: markers,
    );
  }

  static const _minViewport = Size(560, 420);
  static const _maxScale = 1.25;
  // Below this scale outlines thin out to near-invisible hairlines, so small
  // nodes are drawn as solid markers instead.
  static const _legibleScale = 0.15;
  // On-screen sizes, in logical pixels.
  static const _minDetailExtent = 12.0;
  static const _minMarkerExtent = 2.0;

  /// World-to-thumbnail scale.
  final double scale;

  /// World-to-thumbnail translation, applied before [scale].
  final Offset offset;

  /// Nodes to paint in full, in paint order.
  final List<Node> nodes;

  /// World rects standing in for nodes too small to paint legibly.
  final List<Rect> markers;

  static Rect _contentBounds(List<Node> nodes) {
    final bounds = Node.boundsOf(nodes);
    final w = math.max(bounds.width, 64.0);
    final h = math.max(bounds.height, 64.0);
    final padded = Rect.fromCenter(center: bounds.center, width: w, height: h);
    return padded.inflate(math.max(64.0, math.max(w, h) * 0.18));
  }

  /// There is deliberately no minimum scale: a very large document must still
  /// fit entirely inside the thumbnail.
  static double _fitScale(Rect content, Size size) {
    final effectiveW = math.max(content.width, _minViewport.width);
    final effectiveH = math.max(content.height, _minViewport.height);
    final raw = math.min(size.width / effectiveW, size.height / effectiveH);
    return math.min(raw, _maxScale);
  }

  static Rect _marker(Rect bounds, double scale) {
    final minExtent = _minMarkerExtent / scale;
    return Rect.fromCenter(
      center: bounds.center,
      width: math.max(bounds.width, minExtent),
      height: math.max(bounds.height, minExtent),
    );
  }
}
