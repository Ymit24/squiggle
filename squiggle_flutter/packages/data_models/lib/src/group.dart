/// A group record. Groups share the node id space and own no geometry: their
/// members point at them through `groupId` and keep world-space positions.
final class Group {
  const Group({required this.id, this.groupId});

  factory Group.fromJson(Map<String, dynamic> json) =>
      Group(id: json['id'] as int, groupId: json['groupId'] as int?);

  final int id;

  /// The enclosing group, if any.
  final int? groupId;

  @override
  int get hashCode => Object.hash(id, groupId);

  Map<String, dynamic> toJson() => {'id': id, 'groupId': ?groupId};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Group && id == other.id && groupId == other.groupId;
}
