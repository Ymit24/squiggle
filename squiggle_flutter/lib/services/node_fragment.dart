import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// Ids of inserted copies: the top-level ones, and each node's copy by the id
/// of its original.
typedef InsertedCopies = ({
  List<NodeId> topLevel,
  Map<NodeId, NodeId> copiesById,
});

/// Points references between the originals in [copiesById] at their copies, and
/// makes the copies forget every other reference.
void retargetCopies(Document document, Map<NodeId, NodeId> copiesById) {
  for (final copyId in copiesById.values) {
    document.requireNodeById(copyId).remapReferences((id) => copiesById[id]);
  }
}

/// A detached copy of some nodes and the groups among them, for duplicating
/// and pasting.
///
/// Copies keep their ids until inserted. A `groupId` naming a group outside
/// the fragment is the parent its copy is inserted into.
class NodeFragment {
  NodeFragment({required this.nodes, required this.groups});

  /// Copies nodes and groups [ids] with everything inside them.
  factory NodeFragment.copy(Document document, Iterable<NodeId> ids) {
    bool copied(NodeId id) => ids.any((unit) => document.isWithin(id, unit));
    return NodeFragment(
      nodes: [
        for (final node in document.nodes)
          if (copied(node.id)) node.copyWith(),
      ],
      groups: [
        for (final group in document.groups)
          if (copied(group.id)) group.copyWith(),
      ],
    );
  }

  /// Reads a payload as a document would load, so membership in groups
  /// missing from the payload, and membership cycles, are repaired.
  factory NodeFragment.fromJson(Map<String, dynamic> json) {
    final document = Document.fromDataModel(
      data.Document(
        nodes: [
          for (final raw in json['nodes'] as List<dynamic>)
            data.Node.fromJson(Map<String, dynamic>.from(raw as Map)),
        ],
        groups: [
          for (final raw in json['groups'] as List<dynamic>? ?? const [])
            data.Group.fromJson(Map<String, dynamic>.from(raw as Map)),
        ],
      ),
    );
    return NodeFragment(
      nodes: document.nodes.toList(),
      groups: document.groups.toList(),
    );
  }

  /// Nodes in paint order.
  final List<Node> nodes;
  final List<Group> groups;

  /// Forgets parents outside the fragment, so it can be pasted anywhere.
  NodeFragment detached() {
    final ids = {for (final group in groups) group.id};
    NodeId? inside(NodeId? id) => ids.contains(id) ? id : null;
    return NodeFragment(
      nodes: [
        for (final node in nodes)
          node.copyWith()..groupId = inside(node.groupId),
      ],
      groups: [
        for (final group in groups)
          group.copyWith()..groupId = inside(group.groupId),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'nodes': [for (final node in nodes) node.toDataModel().toJson()],
    'groups': [for (final group in groups) group.toDataModel().toJson()],
  };

  /// Inserts copies with fresh ids at paint [index], moved by [offset]. Copies
  /// without a parent join [parent]. Copies still refer to the originals until
  /// [retargetCopies], which callers run once everything is inserted.
  InsertedCopies insertInto(
    Transaction transaction, {
    required int index,
    NodeId? parent,
    Offset offset = Offset.zero,
  }) {
    final fresh = {
      for (final group in groups) group.id: transaction.addGroup(Group()),
    };
    final topLevel = <NodeId>[];
    final copiesById = <NodeId, NodeId>{};
    NodeId? rehome(NodeId copyId, NodeId? groupId) {
      final inside = fresh[groupId]?.id;
      if (inside == null) topLevel.add(copyId);
      return inside ?? groupId ?? parent;
    }

    for (final group in groups) {
      final copy = fresh[group.id]!;
      copy.groupId = rehome(copy.id, group.groupId);
    }
    for (final (offsetIndex, node) in nodes.indexed) {
      final copy = node.copyWith(id: noId, origin: node.origin + offset);
      transaction.add(copy, index: index + offsetIndex);
      copy.groupId = rehome(copy.id, node.groupId);
      copiesById[node.id] = copy.id;
    }
    return (topLevel: topLevel, copiesById: copiesById);
  }
}
