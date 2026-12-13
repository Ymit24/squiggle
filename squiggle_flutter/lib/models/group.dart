import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';

/// A set of nodes and groups that select and move together.
///
/// Groups share the node id space but own no geometry: members point at their
/// group through `groupId`, keep world-space positions, and give the group its
/// bounds.
class Group {
  Group({this.id = noId, this.groupId, this.layout});

  factory Group.fromDataModel(data.Group raw) => Group(
    id: NodeId.newId(raw.id),
    groupId: raw.groupId == null ? null : NodeId.newId(raw.groupId!),
    layout: raw.layout == null ? null : StackLayout.fromDataModel(raw.layout!),
  );

  NodeId id;

  /// The enclosing group, if any.
  NodeId? groupId;

  /// Auto layout for the members, applied whenever an edit commits.
  StackLayout? layout;

  data.Group toDataModel() => data.Group(
    id: id.value,
    groupId: groupId?.value,
    layout: layout?.toDataModel(),
  );

  void restoreFromDataModel(data.Group raw) {
    final restored = Group.fromDataModel(raw);
    groupId = restored.groupId;
    layout = restored.layout;
  }

  Group copyWith({NodeId? id}) =>
      Group(id: id ?? this.id, groupId: groupId, layout: layout);
}
