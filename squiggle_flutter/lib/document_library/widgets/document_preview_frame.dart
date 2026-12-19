import 'dart:math' as math;
import 'dart:ui';

import 'package:squiggle_flutter/models/node.dart';

/// How a document's saved camera view is drawn within a thumbnail.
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

  /// Shows the world-space [view] in [size], scaled to fill it and centered,
  /// so the edges of a view with a different shape are cropped.
  factory DocumentPreviewFrame.camera(List<Node> nodes, Rect view, Size size) {
    final scale = math.max(size.width / view.width, size.height / view.height);
    final shown = Rect.fromCenter(
      center: view.center,
      width: size.width / scale,
      height: size.height / scale,
    );
    final detailed = <Node>[];
    final markers = <Rect>[];
    for (final node in nodes) {
      final bounds = node.bounds();
      if (!bounds.overlaps(shown)) continue;
      if (scale >= _legibleScale ||
          bounds.longestSide * scale >= _minDetailExtent) {
        detailed.add(node);
      } else {
        markers.add(_marker(bounds, scale));
      }
    }
    return DocumentPreviewFrame._(
      scale: scale,
      offset: size.center(Offset.zero) - view.center * scale,
      nodes: detailed,
      markers: markers,
    );
  }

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

  static Rect _marker(Rect bounds, double scale) {
    final minExtent = _minMarkerExtent / scale;
    return Rect.fromCenter(
      center: bounds.center,
      width: math.max(bounds.width, minExtent),
      height: math.max(bounds.height, minExtent),
    );
  }
}
