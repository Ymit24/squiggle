import 'package:collection/collection.dart';
import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// One in-progress document edit.
///
/// Nodes must be watched before they change. Group records and paint order
/// are captured when the edit begins.
abstract interface class Transaction {
  String get label;
  bool get isOpen;

  /// Captures each existing node before its first mutation.
  void watch(Iterable<Node> nodes);

  /// Captures [node], then applies [change].
  void update<T extends Node>(T node, void Function(T node) change);

  /// Adds a node at paint [index] (default: on top) as part of this edit.
  T add<T extends Node>(T node, {int? index});

  /// Adds a group record as part of this edit.
  Group addGroup(Group group);

  /// Moves node or group [id] into group [groupId], or out of every group
  /// when it is null.
  void setGroup(NodeId id, NodeId? groupId);

  /// Removes nodes and groups; a group takes everything inside it.
  void removeAll(Iterable<NodeId> ids);

  /// Sets the paint order of every node.
  void reorder(Iterable<NodeId> ids);

  /// Brings nodes that follow other nodes up to date with them. [commit] does
  /// this too; call it to keep a gesture live while the edit is open.
  void settle();

  /// Closes the edit and returns its change, or null when nothing changed.
  Commit? commit();

  /// Restores the document to its state before this edit.
  void cancel();
}

/// An immutable, replayable document change.
abstract interface class Commit {
  String get label;
  int get affectedNodeCount;
  bool get changesOrder;

  void undo(Document document);
  void redo(Document document);
}

typedef _NodeStates = Map<NodeId, data.Node?>;
typedef _GroupStates = Map<NodeId, data.Group?>;

final class DocumentTransaction implements Transaction {
  DocumentTransaction({required this.document, required this.label})
    : _groupsBefore = _groupStates(document),
      _orderBefore = _order(document);

  final Document document;

  @override
  final String label;

  final _NodeStates _nodesBefore = {};
  final _GroupStates _groupsBefore;
  final List<NodeId> _orderBefore;
  bool _isOpen = true;

  @override
  bool get isOpen => _isOpen;

  @override
  void watch(Iterable<Node> nodes) {
    _ensureOpen();
    for (final node in nodes) {
      if (!identical(document.nodeById(node.id), node)) {
        throw ArgumentError.value(node, 'nodes', 'Node is not in the document');
      }
      _nodesBefore.putIfAbsent(node.id, node.toDataModel);
    }
  }

  @override
  void update<T extends Node>(T node, void Function(T node) change) {
    watch([node]);
    change(node);
  }

  @override
  T add<T extends Node>(T node, {int? index}) {
    _ensureOpen();
    document.addNode(node, index: index);
    _nodesBefore.putIfAbsent(node.id, () => null);
    return node;
  }

  @override
  Group addGroup(Group group) {
    _ensureOpen();
    return document.addGroup(group);
  }

  @override
  void setGroup(NodeId id, NodeId? groupId) {
    _ensureOpen();
    if (document.nodeById(id) case final node?) {
      update(node, (node) => node.groupId = groupId);
    } else {
      document.groupById(id)!.groupId = groupId;
    }
  }

  @override
  void removeAll(Iterable<NodeId> ids) {
    _ensureOpen();
    final targets = ids.toList();
    watch(targets.expand(document.nodesIn).toSet());
    document.removeAll(targets);
  }

  @override
  void reorder(Iterable<NodeId> ids) {
    _ensureOpen();
    document.reorder(ids);
  }

  @override
  void settle() {
    _ensureOpen();
    for (final node in document.nodes) {
      if (node.references.isEmpty) continue;
      update(node, (node) => node.followReferences(document));
    }
  }

  @override
  Commit? commit() {
    _ensureOpen();
    settle();
    document.normalize(beforeRegroup: (node) => watch([node]));

    final nodes = _changes(_nodesBefore, (id) {
      return document.nodeById(id)?.toDataModel();
    });
    final groups = _changes({
      ..._groupsBefore,
      for (final group in document.groups)
        if (!_groupsBefore.containsKey(group.id)) group.id: null,
    }, (id) => document.groupById(id)?.toDataModel());
    final orderAfter = _order(document);
    final orderChanged = !const ListEquality<NodeId>().equals(
      _orderBefore,
      orderAfter,
    );
    _isOpen = false;
    if (nodes.before.isEmpty && groups.before.isEmpty && !orderChanged) {
      return null;
    }

    return DocumentCommit._(
      label: label,
      nodesBefore: nodes.before,
      nodesAfter: nodes.after,
      groupsBefore: groups.before,
      groupsAfter: groups.after,
      orderBefore: orderChanged ? _orderBefore : null,
      orderAfter: orderChanged ? orderAfter : null,
    );
  }

  @override
  void cancel() {
    _ensureOpen();
    _apply(
      document,
      nodes: _nodesBefore,
      groups: {
        ..._groupsBefore,
        for (final group in document.groups)
          if (!_groupsBefore.containsKey(group.id)) group.id: null,
      },
      order: _orderBefore,
    );
    _isOpen = false;
  }

  void _ensureOpen() {
    if (!_isOpen) throw StateError('Edit is already closed');
  }

  static _GroupStates _groupStates(Document document) => {
    for (final group in document.groups) group.id: group.toDataModel(),
  };

  static List<NodeId> _order(Document document) =>
      List.unmodifiable(document.nodes.map((node) => node.id));

  /// The entries of [before] whose current state differs, as before/after.
  static ({Map<NodeId, T?> before, Map<NodeId, T?> after}) _changes<T>(
    Map<NodeId, T?> before,
    T? Function(NodeId id) current,
  ) {
    final changedBefore = <NodeId, T?>{};
    final changedAfter = <NodeId, T?>{};
    for (final entry in before.entries) {
      final state = current(entry.key);
      if (entry.value != state) {
        changedBefore[entry.key] = entry.value;
        changedAfter[entry.key] = state;
      }
    }
    return (before: changedBefore, after: changedAfter);
  }
}

final class DocumentCommit implements Commit {
  DocumentCommit._({
    required this.label,
    required _NodeStates nodesBefore,
    required _NodeStates nodesAfter,
    required _GroupStates groupsBefore,
    required _GroupStates groupsAfter,
    required this._orderBefore,
    required this._orderAfter,
  }) : _nodesBefore = Map.unmodifiable(nodesBefore),
       _nodesAfter = Map.unmodifiable(nodesAfter),
       _groupsBefore = Map.unmodifiable(groupsBefore),
       _groupsAfter = Map.unmodifiable(groupsAfter),
       assert((_orderBefore == null) == (_orderAfter == null));

  @override
  final String label;

  final _NodeStates _nodesBefore;
  final _NodeStates _nodesAfter;
  final _GroupStates _groupsBefore;
  final _GroupStates _groupsAfter;
  final List<NodeId>? _orderBefore;
  final List<NodeId>? _orderAfter;

  @override
  int get affectedNodeCount => _nodesBefore.length;

  @override
  bool get changesOrder => _orderBefore != null;

  @override
  void undo(Document document) => _apply(
    document,
    nodes: _nodesBefore,
    groups: _groupsBefore,
    order: _orderBefore,
  );

  @override
  void redo(Document document) => _apply(
    document,
    nodes: _nodesAfter,
    groups: _groupsAfter,
    order: _orderAfter,
  );
}

/// Restores one saved side: null states remove records, and others restore
/// them in place or recreate them. Adding or removing a node always changes
/// the paint order, which is then reapplied.
void _apply(
  Document document, {
  required _NodeStates nodes,
  required _GroupStates groups,
  required List<NodeId>? order,
}) {
  for (final MapEntry(key: id, value: state) in groups.entries) {
    switch ((state, document.groupById(id))) {
      case (null, _):
        document.removeGroup(id);
      case (final state?, final group?):
        group.restoreFromDataModel(state);
      case (final state?, null):
        document.addGroup(Group.fromDataModel(state));
    }
  }
  for (final MapEntry(key: id, value: state) in nodes.entries) {
    switch ((state, document.nodeById(id))) {
      case (null, _):
        document.removeNode(id);
      case (final state?, final node?):
        node.restoreFromDataModel(state);
      case (final state?, null):
        document.addNode(Node.fromDataModel(state));
    }
  }
  if (order != null) document.reorder(order);
}
