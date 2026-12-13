import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_layout.dart';

/// Aligning needs two selected units; a group counts as one box.
bool canAlignSelection(EditorContext context) =>
    ResolvedSelection.of(context).units.length >= 2;

bool canDistributeSelection(EditorContext context) =>
    ResolvedSelection.of(context).units.length >= 3;

void alignSelection(EditorContext context, NodeAlignment alignment) =>
    _moveUnits(context, (bounds) => alignmentDeltas(bounds, alignment));

void distributeSelection(
  EditorContext context,
  NodeDistribution distribution,
) => _moveUnits(context, (bounds) => distributionDeltas(bounds, distribution));

/// Moves every node of each selected unit by that unit's delta.
void _moveUnits(
  EditorContext context,
  List<Offset> Function(List<Rect> unitBounds) deltasFor,
) {
  final units = ResolvedSelection.of(context).nodesPerUnit;
  final deltas = deltasFor([for (final nodes in units) Node.boundsOf(nodes)]);
  final moves = [
    for (final (index, nodes) in units.indexed)
      for (final node in nodes) (node, deltas[index]),
  ];
  context.history.run('Layout selection', (transaction) {
    for (final (node, delta) in moves) {
      transaction.update(node, (node) => node.origin += delta);
    }
  });
}
