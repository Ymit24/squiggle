import 'package:collection/collection.dart';
import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/editor/history/document_change.dart';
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

  /// What [undo] applies.
  DocumentChange get before;

  /// What [redo] applies.
  DocumentChange get after;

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
  Commit? commit() {
    _ensureOpen();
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
      before: DocumentChange(
        nodes: Map.unmodifiable(nodes.before),
        groups: Map.unmodifiable(groups.before),
        order: orderChanged ? _orderBefore : null,
      ),
      after: DocumentChange(
        nodes: Map.unmodifiable(nodes.after),
        groups: Map.unmodifiable(groups.after),
        order: orderChanged ? orderAfter : null,
      ),
    );
  }

  @override
  void cancel() {
    _ensureOpen();
    DocumentChange(
      nodes: _nodesBefore,
      groups: {
        ..._groupsBefore,
        for (final group in document.groups)
          if (!_groupsBefore.containsKey(group.id)) group.id: null,
      },
      order: _orderBefore,
    ).applyTo(document);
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
    required this.before,
    required this.after,
  });

  @override
  final String label;

  @override
  final DocumentChange before;

  @override
  final DocumentChange after;

  @override
  int get affectedNodeCount => before.nodes.length;

  @override
  bool get changesOrder => before.order != null;

  @override
  void undo(Document document) => before.applyTo(document);

  @override
  void redo(Document document) => after.applyTo(document);
}
