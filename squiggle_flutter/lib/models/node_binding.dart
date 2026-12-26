import 'dart:ui';

import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// Attaches one end of a line to another feature. The end floats: it sits where
/// the line toward the target's center crosses the target's outline.
class NodeBinding {
  const NodeBinding(this.targetId);

  factory NodeBinding.fromDataModel(Map<String, dynamic> raw) =>
      NodeBinding(NodeId.newId(raw['target'] as int));

  final NodeId targetId;

  Map<String, dynamic> toDataModel() => {'target': targetId.value};
}

/// Whether line ends may bind to [feature]. Open lines cannot be targets, so a
/// target never follows anything itself and bindings cannot form chains.
bool canBindTo(Feature feature) => switch (feature.kind) {
  FeatureKindPolyline(:final isClosed) => isClosed,
  _ => true,
};

/// World [points] with the ends moved onto [start]'s and [end]'s outlines.
/// Ends of a two-point line bound at both ends aim at the other target's
/// center, so neither end depends on where the other one lands.
List<Offset> resolveBoundEnds(
  List<Offset> points, {
  Feature? start,
  Feature? end,
}) {
  final resolved = List.of(points);
  final isDirect = points.length == 2;
  if (start != null) {
    final aim = isDirect && end != null ? end.center() : points[1];
    resolved.first = start.outlinePointToward(aim);
  }
  if (end != null) {
    final aim = isDirect && start != null
        ? start.center()
        : points[points.length - 2];
    resolved.last = end.outlinePointToward(aim);
  }
  return resolved;
}
