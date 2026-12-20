import 'package:data_models/src/feature.dart';

abstract class Node {
  const Node({
    required this.id,
    required this.originX,
    required this.originY,
    this.groupId,
    this.rotation = 0,
  });

  factory Node.fromJson(Map<String, dynamic> json) => switch (json['type']) {
    'feature' => Feature.fromJson(json),
    _ => throw FormatException('Unknown node type: ${json['type']}'),
  };

  final int id;

  /// World-space position.
  final double originX;
  final double originY;

  /// The innermost group this node belongs to, if any.
  final int? groupId;

  /// Clockwise rotation in radians about the center of the node's unrotated
  /// frame. Absent from older documents, which are unrotated.
  final double rotation;

  Map<String, dynamic> toJson();

  Map<String, dynamic> baseJson(String type) => {
    'type': type,
    'id': id,
    'originX': originX,
    'originY': originY,
    'groupId': ?groupId,
    if (rotation != 0) 'rotation': rotation,
  };
}
