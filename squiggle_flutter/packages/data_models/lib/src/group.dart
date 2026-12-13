import 'package:data_models/src/stack_layout.dart';

/// A group record. Groups share the node id space and own no geometry: their
/// members point at them through `groupId` and keep world-space positions.
final class Group {
  const Group({required this.id, this.groupId, this.layout});

  factory Group.fromJson(Map<String, dynamic> json) => Group(
    id: json['id'] as int,
    groupId: json['groupId'] as int?,
    layout: switch (json['layout']) {
      final Map<String, dynamic> layout => StackLayout.fromJson(layout),
      _ => null,
    },
  );

  final int id;

  /// The enclosing group, if any.
  final int? groupId;

  /// Auto layout for the members, if any.
  final StackLayout? layout;

  @override
  int get hashCode => Object.hash(id, groupId, layout);

  Map<String, dynamic> toJson() => {
    'id': id,
    'groupId': ?groupId,
    'layout': ?layout?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Group &&
          id == other.id &&
          groupId == other.groupId &&
          layout == other.layout;
}
