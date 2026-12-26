import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

/// Something drawn on the canvas. Every node is positioned in world space;
/// [groupId] records membership only and never changes coordinates.
abstract class Node {
  factory Node.fromDataModel(data.Node raw) => switch (raw) {
    data.Feature feature => Feature.fromDataModel(feature),
    _ => throw FormatException('Unknown node type: ${raw.runtimeType}'),
  };

  Node({this.id = noId, required this.origin, this.groupId, this.rotation = 0});

  NodeId id;

  Offset origin;

  /// The innermost group this node belongs to, if any.
  NodeId? groupId;

  /// Clockwise rotation in radians about the center of [bounds].
  double rotation;

  /// Other nodes this node refers to by id.
  Iterable<NodeId> get references => const [];

  /// Returns the union of [nodes] world bounds.
  static Rect boundsOf(Iterable<Node> nodes) {
    Rect? rect;
    for (final node in nodes) {
      final bounds = node.worldBounds();
      rect = rect?.expandToInclude(bounds) ?? bounds;
    }
    return rect ?? Rect.zero;
  }

  /// The one of [nodes] whose center is closest to [point].
  static Node closestTo(Offset point, Iterable<Node> nodes) =>
      minBy(nodes, (node) => (node.center() - point).distanceSquared)!;

  /// The frame selection chrome wraps around [nodes]: a lone node's own
  /// rotated frame, otherwise the unrotated union of their world bounds.
  static RotatedRect frameOf(List<Node> nodes) =>
      nodes.length == 1 ? nodes.single.frame() : RotatedRect(boundsOf(nodes));

  /// The unrotated bounds. A node turns about their center, so this is the
  /// frame that painting, resizing, and the node's own geometry work in.
  Rect bounds();

  RotatedRect frame() => RotatedRect(bounds(), rotation);

  /// The smallest axis-aligned rect holding the node as it appears.
  Rect worldBounds() => frame().aabb;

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

  /// Replaces each of [references] with what [remap] gives for it, forgetting
  /// those it maps to null.
  void remapReferences(NodeId? Function(NodeId id) remap) {}

  /// Updates whatever this node derives from its [references], and forgets
  /// those that no longer hold in [document].
  void followReferences(Document document) {}

  /// Runs [edit], which reshapes the unrotated frame, then restores where the
  /// unchanged parts of the node appear. Turning about the frame's center
  /// would otherwise swing them whenever the center moves.
  void editFrame(void Function() edit) {
    final before = center();
    edit();
    if (rotation == 0) return;
    final shift = before - center();
    origin += shift - rotateOffset(shift, rotation);
  }

  /// Turns the node by [angle] radians about world point [pivot].
  void rotateAround(Offset pivot, double angle) {
    final before = center();
    origin += rotateOffset(before - pivot, angle) + pivot - before;
    rotation = normalizeAngle(rotation + angle);
  }
}
