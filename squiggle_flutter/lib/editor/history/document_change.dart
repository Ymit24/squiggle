import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// The state some records were left in by an edit, undo, or redo, in a form
/// that can be applied to this or another copy of the document.
final class DocumentChange {
  const DocumentChange({
    required this.nodes,
    required this.groups,
    required this.order,
  });

  factory DocumentChange.fromJson(Map<String, dynamic> json) => DocumentChange(
    nodes: _records(json['nodes'], data.Node.fromJson),
    groups: _records(json['groups'], data.Group.fromJson),
    order: (json['order'] as List<dynamic>?)
        ?.map((id) => NodeId.newId(id as int))
        .toList(),
  );

  /// Null states are removed records.
  final Map<NodeId, data.Node?> nodes;
  final Map<NodeId, data.Group?> groups;

  /// The paint order of every node, when the edit changed it.
  final List<NodeId>? order;

  Map<String, dynamic> toJson() => {
    'nodes': {
      for (final MapEntry(:key, :value) in nodes.entries)
        '${key.value}': value?.toJson(),
    },
    'groups': {
      for (final MapEntry(:key, :value) in groups.entries)
        '${key.value}': value?.toJson(),
    },
    'order': order?.map((id) => id.value).toList(),
  };

  /// Removes, updates, or recreates each record. Records this change does not
  /// name are left alone, so it applies to a document that has moved on.
  void applyTo(Document document) {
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
    if (order case final order?) document.restoreOrder(order);
  }

  static Map<NodeId, T?> _records<T>(
    Object? json,
    T Function(Map<String, dynamic> json) parse,
  ) => {
    for (final MapEntry(:key, :value)
        in (json! as Map<String, dynamic>).entries)
      NodeId.newId(int.parse(key)): value == null
          ? null
          : parse(value as Map<String, dynamic>),
  };
}
