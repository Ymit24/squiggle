import 'dart:convert';

import 'package:data_models/src/document_session.dart';
import 'package:data_models/src/group.dart';
import 'package:data_models/src/nested_groups_migration.dart';
import 'package:data_models/src/node.dart';

const dataModelFormatVersion = 3;

final class Document {
  const Document({
    this.name = 'Untitled',
    this.nodes = const [],
    this.groups = const [],
    this.session = const DocumentSession(),
  });

  /// Reads the current format, and version 2 by flattening its nested groups.
  factory Document.fromJson(Map<String, dynamic> json) =>
      switch (json['version']) {
        dataModelFormatVersion => Document._fromCurrentJson(json),
        2 => Document._fromCurrentJson({
          ...json,
          ...flattenNestedGroups(json['nodes'] as List<dynamic>),
        }),
        final version => throw FormatException(
          'Unsupported document version: $version',
        ),
      };

  factory Document._fromCurrentJson(Map<String, dynamic> json) => Document(
    name: json['name'] as String? ?? 'Untitled',
    nodes: [
      for (final node in json['nodes'] as List<dynamic>)
        Node.fromJson(node as Map<String, dynamic>),
    ],
    groups: [
      for (final group in json['groups'] as List<dynamic>? ?? const [])
        Group.fromJson(group as Map<String, dynamic>),
    ],
    session: json['session'] is Map<String, dynamic>
        ? DocumentSession.fromJson(json['session'] as Map<String, dynamic>)
        : const DocumentSession(),
  );

  factory Document.decode(String value) =>
      Document.fromJson(jsonDecode(value) as Map<String, dynamic>);

  final String name;

  /// Every node in paint order, positioned in world space.
  final List<Node> nodes;
  final List<Group> groups;
  final DocumentSession session;

  Map<String, dynamic> toJson() => {
    'version': dataModelFormatVersion,
    'name': name,
    'nodes': nodes.map((node) => node.toJson()).toList(),
    'groups': groups.map((group) => group.toJson()).toList(),
    'session': session.toJson(),
  };

  String encode() => jsonEncode(toJson());
}
