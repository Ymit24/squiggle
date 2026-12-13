import 'package:collection/collection.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/node_id.dart';

enum LayerOrder { backward, forward, back, front }

/// The paint order after moving each selected unit among its siblings. A
/// group moves as one block. Null when nothing would move.
List<NodeId>? _newOrder(EditorContext context, LayerOrder action) {
  final selection = ResolvedSelection.of(context);
  if (selection.isEmpty) return null;
  final document = context.document;
  final before = [for (final node in document.nodes) node.id];
  final selected = selection.units.toSet();
  var order = before;
  for (final parent in {for (final id in selected) document.groupIdOf(id)}) {
    order = _reorderMembers(document, order, parent, selected, action);
  }
  return const ListEquality<NodeId>().equals(order, before) ? null : order;
}

/// Reorders [scope]'s members within the paint slots their nodes occupy.
List<NodeId> _reorderMembers(
  Document document,
  List<NodeId> order,
  NodeId? scope,
  Set<NodeId> selected,
  LayerOrder action,
) {
  final slots = <int>[];
  final blocks = <NodeId, List<NodeId>>{};
  for (final (index, id) in order.indexed) {
    final member = document.memberOf(id, scope);
    if (member == null) continue;
    slots.add(index);
    (blocks[member] ??= []).add(id);
  }
  final members = _moved(blocks.keys.toList(), selected, action);
  final sequence = members.expand((member) => blocks[member]!).toList();
  final result = [...order];
  for (final (index, slot) in slots.indexed) {
    result[slot] = sequence[index];
  }
  return result;
}

List<NodeId> _moved(
  List<NodeId> members,
  Set<NodeId> selected,
  LayerOrder action,
) {
  final order = [...members];
  switch (action) {
    case LayerOrder.backward:
      for (var i = 1; i < order.length; i++) {
        if (selected.contains(order[i]) && !selected.contains(order[i - 1])) {
          order.swap(i, i - 1);
        }
      }
    case LayerOrder.forward:
      for (var i = order.length - 2; i >= 0; i--) {
        if (selected.contains(order[i]) && !selected.contains(order[i + 1])) {
          order.swap(i, i + 1);
        }
      }
    case LayerOrder.back:
      return [
        ...order.where(selected.contains),
        ...order.whereNot(selected.contains),
      ];
    case LayerOrder.front:
      return [
        ...order.whereNot(selected.contains),
        ...order.where(selected.contains),
      ];
  }
  return order;
}

bool canReorderSelectedNodes(EditorContext context, LayerOrder action) =>
    _newOrder(context, action) != null;

void reorderSelectedNodes(EditorContext context, LayerOrder action) {
  final order = _newOrder(context, action);
  if (order == null) return;
  context.history.run('Reorder selection', (transaction) {
    transaction.reorder(order);
  });
}
