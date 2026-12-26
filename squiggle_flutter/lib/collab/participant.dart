import 'dart:ui';

import 'package:squiggle_flutter/models/node_id.dart';

const _colors = [
  Color(0xFFF97316),
  Color(0xFF22C55E),
  Color(0xFFEC4899),
  Color(0xFF3B82F6),
  Color(0xFFA855F7),
  Color(0xFFEAB308),
];

/// Where someone in a session is pointing and what they have selected.
class Participant {
  const Participant({
    required this.id,
    required this.name,
    this.cursor,
    this.selection = const [],
  });

  /// Reads a presence message, taking [id] over the one it claims.
  factory Participant.fromJson(Map<String, dynamic> json, {int? id}) {
    final cursor = json['cursor'] as List<dynamic>?;
    return Participant(
      id: id ?? json['id'] as int,
      name: json['name'] as String,
      cursor: cursor == null
          ? null
          : Offset(
              (cursor[0] as num).toDouble(),
              (cursor[1] as num).toDouble(),
            ),
      selection: [
        for (final id in json['selection'] as List<dynamic>)
          NodeId.newId(id as int),
      ],
    );
  }

  final int id;
  final String name;

  /// World position of their pointer, or null when it is off their canvas.
  final Offset? cursor;
  final List<NodeId> selection;

  Color get color => _colors[id % _colors.length];

  Map<String, dynamic> toJson() => {
    'type': 'presence',
    'id': id,
    'name': name,
    'cursor': cursor == null ? null : [cursor!.dx, cursor!.dy],
    'selection': [for (final id in selection) id.value],
  };
}
