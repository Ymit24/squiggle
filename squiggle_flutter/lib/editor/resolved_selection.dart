import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';

/// What the current selection means: the selected units (nodes or groups)
/// and every node they stand for.
///
/// Selection chrome and arrangement work per unit; edits such as moving,
/// restyling, and deleting apply to [nodes].
class ResolvedSelection {
  ResolvedSelection(
    this.document,
    Iterable<NodeId> ids, {
    NodeId? enteredGroupId,
  }) : enteredGroup = enteredGroupId == null
           ? null
           : document.groupById(enteredGroupId),
       units = _outermost(document, ids);

  factory ResolvedSelection.of(EditorContext context) => ResolvedSelection(
    context.document,
    context.selection.selectedNodeIds,
    enteredGroupId: context.selection.enteredGroupId,
  );

  final Document document;

  /// The entered group, when it still exists.
  final Group? enteredGroup;

  /// Selected ids that exist and do not lie inside another selected unit.
  final List<NodeId> units;

  /// Every selected node, including those inside selected groups, in paint
  /// order.
  late final List<Node> nodes = [
    for (final node in document.nodes)
      if (_unitOf(node.id) != null) node,
  ];

  late final List<Feature> features = nodes.whereType<Feature>().toList();

  late final Set<NodeId> _unitSet = units.toSet();

  bool get isEmpty => units.isEmpty;

  /// The selected node, when the selection is exactly one node.
  Node? get singleNode =>
      units.length == 1 ? document.nodeById(units.single) : null;

  Rect get bounds => Node.boundsOf(nodes);

  /// The frame to draw selection chrome in: a lone node's own rotated frame,
  /// otherwise the unrotated union of [nodes].
  RotatedRect get frame => Node.frameOf(nodes);

  /// [nodes] split per unit, in [units] order.
  List<List<Node>> get nodesPerUnit {
    final perUnit = {for (final id in units) id: <Node>[]};
    for (final node in nodes) {
      perUnit[_unitOf(node.id)]!.add(node);
    }
    return perUnit.values.toList();
  }

  /// The selected unit that is or holds node or group [id], if any.
  NodeId? _unitOf(NodeId id) => _unitSet.contains(id)
      ? id
      : document
            .ancestorsOf(id)
            .map((group) => group.id)
            .firstWhereOrNull(_unitSet.contains);

  static List<NodeId> _outermost(Document document, Iterable<NodeId> ids) {
    final existing = ids.where(document.contains).toSet();
    return [
      for (final id in existing)
        if (!document.ancestorsOf(id).any((g) => existing.contains(g.id))) id,
    ];
  }
}
