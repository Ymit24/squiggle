import 'dart:math' as math;
import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';

/// Whether the selection can take auto layout: one group without it, or
/// several units to wrap in a new auto layout group.
bool canAddAutoLayout(EditorContext context) {
  final selection = ResolvedSelection.of(context);
  final group = selection.singleGroup;
  return group == null ? selection.units.length > 1 : group.layout == null;
}

/// Gives the selected group auto layout, or wraps the selected units in a new
/// group with it. The direction follows how the units are spread out.
void addAutoLayout(EditorContext context) {
  if (!canAddAutoLayout(context)) return;
  final selection = ResolvedSelection.of(context);
  final document = context.document;
  final group = selection.singleGroup;
  final units = group == null ? selection.units : document.membersOf(group.id);
  final centers = [for (final id in units) document.boundsOf(id).center];
  double spread(double Function(Offset) axis) =>
      centers.map(axis).reduce(math.max) - centers.map(axis).reduce(math.min);
  final layout = StackLayout(
    direction: spread((c) => c.dx) > spread((c) => c.dy)
        ? StackDirection.row
        : StackDirection.column,
  );
  if (group == null) {
    groupSelectedNodes(context, layout: layout);
  } else {
    setStackLayout(context, group, layout);
  }
}

/// Sets or, with null, removes [group]'s auto layout as one undo step.
void setStackLayout(EditorContext context, Group group, StackLayout? layout) {
  if (group.layout == layout) return;
  context.history.run(
    layout == null ? 'Remove auto layout' : 'Auto layout',
    (_) => group.layout = layout,
  );
}

/// Re-solves every auto layout group, innermost first, as an edit commits.
void applyStackLayouts(Document document, Transaction transaction) {
  final stacks = document.groups.where((group) => group.layout != null).toList()
    ..sort(
      (a, b) => document
          .ancestorsOf(b.id)
          .length
          .compareTo(document.ancestorsOf(a.id).length),
    );
  for (final group in stacks) {
    _solve(document, transaction, group);
  }
}

void _solve(Document document, Transaction transaction, Group group) {
  final units = document.membersOf(group.id).map(document.nodesIn).toList();
  final deltas = group.layout!.deltas([
    for (final nodes in units) Node.boundsOf(nodes),
  ], _anchor(units.expand((nodes) => nodes), transaction));
  for (final (index, nodes) in units.indexed) {
    final delta = deltas[index];
    if (delta.distance < 1e-6) continue;
    for (final node in nodes) {
      transaction.update(node, (node) => node.origin += delta);
    }
  }
}

/// The stack's top-left when the edit began, carried along when every member
/// moved together: dragging one member never drags the whole stack.
Offset _anchor(Iterable<Node> nodes, Transaction transaction) {
  final moves = <Offset>{};
  var anchor = const Offset(double.infinity, double.infinity);
  for (final node in nodes) {
    final start = transaction.startOriginOf(node);
    if (start == null) continue;
    final moved = node.origin - start;
    final topLeft = node.bounds().topLeft - moved;
    moves.add(moved);
    anchor = Offset(
      math.min(anchor.dx, topLeft.dx),
      math.min(anchor.dy, topLeft.dy),
    );
  }
  if (moves.isEmpty) return Node.boundsOf(nodes).topLeft;
  return moves.length == 1 ? anchor + moves.single : anchor;
}
