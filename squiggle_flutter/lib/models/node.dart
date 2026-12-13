import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

/// Something drawn on the canvas. Every node is positioned in world space;
/// [groupId] records membership only and never changes coordinates.
abstract class Node {
  factory Node.fromDataModel(data.Node raw) => switch (raw) {
    data.Feature feature => Feature.fromDataModel(feature),
    _ => throw FormatException('Unknown node type: ${raw.runtimeType}'),
  };

  Node({this.id = noId, required this.origin, this.groupId});

  NodeId id;

  Offset origin;

  /// The innermost group this node belongs to, if any.
  NodeId? groupId;

  /// Returns the union of [nodes] bounds.
  static Rect boundsOf(Iterable<Node> nodes) {
    Rect? rect;
    for (final node in nodes) {
      rect = rect?.expandToInclude(node.bounds()) ?? node.bounds();
    }
    return rect ?? Rect.zero;
  }

  Rect bounds();

  /// Copies keep [groupId]; callers re-home copies that need another group.
  Node copyWith({NodeId? id, Offset? origin});

  data.Node toDataModel();

  void restoreFromDataModel(data.Node raw);

  void paint(
    Canvas canvas,
    ImageRepository imageRepository, {
    Brightness brightness = Brightness.dark,
  });

  bool intersectsRect(Rect rect);

  bool hitTest(Offset worldPoint);

  /// Resizes this node to [bounds]. Nodes whose size follows their contents
  /// may end up near [bounds] rather than exactly on it.
  void resize(Rect bounds);

  Offset center() => bounds().center;
}
