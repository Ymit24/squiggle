import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/services/node_fragment.dart';

/// Copies nodes and groups [ids] into the supplied edit, moved by [offset].
/// Each copy joins its original's group, just above the original, and the
/// copies become the selection. Returns the copies' ids.
List<NodeId> duplicateUnits({
  required Document document,
  required List<NodeId> ids,
  required Transaction transaction,
  Offset offset = Offset.zero,
}) {
  int topIndex(NodeId id) => document.nodes.indexOf(document.nodesIn(id).last);
  // Insert from the top down so earlier insertions do not shift later ones.
  final sources = ids.toList()
    ..sort((a, b) => topIndex(b).compareTo(topIndex(a)));
  final inserted = [
    for (final id in sources)
      NodeFragment.copy(document, [
        id,
      ]).insertInto(transaction, index: topIndex(id) + 1, offset: offset),
  ];
  retargetCopies(document, {
    for (final copies in inserted) ...copies.copiesById,
  });
  return [for (final copies in inserted) ...copies.topLevel];
}

bool canDuplicateSelectedNodes(EditorContext context) =>
    !ResolvedSelection.of(context).isEmpty;

/// Cancels the current interaction and duplicates the selection in one edit.
/// Copies are offset 64 canvas units right and down.
bool duplicateSelectedNodes(EditorContext context) {
  if (!canDuplicateSelectedNodes(context)) return false;
  context.cancelInteraction();
  // Cancellation can remove transient drag copies from the selection.
  final units = ResolvedSelection.of(context).units;
  if (units.isEmpty) return false;
  late final List<NodeId> copies;
  context.history.run('Duplicate selection', (transaction) {
    copies = duplicateUnits(
      document: context.document,
      ids: units,
      transaction: transaction,
      offset: const Offset(64, 64),
    );
  });
  context.selection.setSelection(copies);
  return true;
}
