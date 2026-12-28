import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/editor/history/history.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_binding.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/services/clipboard.dart';
import 'package:squiggle_flutter/services/node_fragment.dart';

import '../support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase sourceDatabase;
  late AppDatabase targetDatabase;
  late ImageRepository source;
  late ImageRepository target;

  setUp(() async {
    sourceDatabase = createTestDatabase();
    targetDatabase = createTestDatabase();
    source = ImageRepository(images: sourceDatabase.imagesDao);
    target = ImageRepository(images: targetDatabase.imagesDao);
  });
  tearDown(() async {
    source.dispose();
    target.dispose();
    await sourceDatabase.close();
    await targetDatabase.close();
  });

  test('groups transfer a shared PNG once and keep their structure', () async {
    final png = await _testPng();
    final imported = (await source.importPngBytes(png))!;
    final outer = Group(id: NodeId.newId(10));
    final nested = Group(id: NodeId.newId(11), groupId: outer.id);
    final image = Feature(
      id: NodeId.newId(12),
      origin: const Offset(5, 7),
      size: const Size(8, 6),
      groupId: nested.id,
      kind: FeatureKindImage(imported.imageId, strokeWidth: 3),
    );
    final fragment = NodeFragment(
      nodes: [
        image,
        image.copyWith(id: NodeId.newId(13)),
        image.copyWith(id: NodeId.newId(14))..groupId = outer.id,
      ],
      groups: [outer, nested],
    );
    final before = fragment.toJson();
    final payload = await encodeNodesForClipboard(fragment, source);
    expect((jsonDecode(payload) as Map)['images'], hasLength(1));
    final decoded = (await decodeNodesFromClipboard(payload, target))!;
    final [first, _, second] = decoded.nodes.cast<Feature>();
    final firstKind = first.kind as FeatureKindImage;
    final secondKind = second.kind as FeatureKindImage;

    expect(decoded.groups.map((group) => (group.id, group.groupId)), [
      (outer.id, null),
      (nested.id, outer.id),
    ]);
    expect(decoded.nodes.map((node) => node.groupId), [
      nested.id,
      nested.id,
      outer.id,
    ]);
    expect(first.origin, image.origin);
    expect(first.size, image.size);
    expect(firstKind.strokeWidth, 3);
    expect(firstKind.imageId, imported.imageId);
    expect(secondKind.imageId, firstKind.imageId);
    expect(await target.readPngBytes(firstKind.imageId), orderedEquals(png));
    expect(
      await targetDatabase.select(targetDatabase.images).get(),
      hasLength(1),
    );
    expect(fragment.toJson(), before);
  });

  test('version 3 payloads with nested groups decode flat', () async {
    final child = Feature(
      id: NodeId.newId(2),
      origin: const Offset(5, 7),
      size: const Size(8, 6),
      kind: FeatureKindRectangle(),
    );
    final payload = jsonEncode({
      'nodes': [
        {
          'type': 'group',
          'id': 1,
          'originX': 100.0,
          'originY': 200.0,
          'children': [
            child.toDataModel().toJson(),
            child.copyWith(id: NodeId.newId(3)).toDataModel().toJson(),
          ],
        },
      ],
      'images': {},
    });

    final decoded = (await decodeNodesFromClipboard(
      payload,
      target,
      nested: true,
    ))!;

    expect(decoded.groups.single.id, NodeId.newId(1));
    for (final node in decoded.nodes) {
      expect(node.origin, const Offset(105, 207));
      expect(node.groupId, NodeId.newId(1));
    }
  });

  test('payloads with damaged groups decode repaired', () async {
    Map<String, dynamic> node(int id, int groupId) => {
      ...Feature(
        id: NodeId.newId(id),
        origin: Offset.zero,
        size: const Size(8, 6),
        kind: FeatureKindRectangle(),
      ).toDataModel().toJson(),
      'groupId': groupId,
    };
    // Groups 1 and 2 contain each other, and node 5's group is missing.
    final payload = jsonEncode({
      'nodes': [node(3, 1), node(4, 1), node(5, 99)],
      'groups': [
        {'id': 1, 'groupId': 2},
        {'id': 2, 'groupId': 1},
      ],
      'images': {},
    });

    final decoded = (await decodeNodesFromClipboard(payload, target))!;

    expect(decoded.groups.map((group) => (group.id, group.groupId)), [
      (NodeId.newId(1), null),
    ]);
    expect(decoded.nodes.map((node) => node.groupId), [
      NodeId.newId(1),
      NodeId.newId(1),
      null,
    ]);
  });

  test('text round-trips without image attachments', () async {
    final feature = Feature(
      id: NodeId.newId(42),
      origin: const Offset(10, 20),
      size: const Size(120, 80),
      kind: FeatureKindText('Hello\nworld'),
    );
    final payload = await encodeNodesForClipboard(
      NodeFragment(nodes: [feature], groups: []),
      source,
    );
    final decoded = (await decodeNodesFromClipboard(payload, target))!;
    expect(
      decoded.nodes.single.toDataModel().toJson(),
      feature.toDataModel().toJson(),
    );
    expect(await targetDatabase.select(targetDatabase.images).get(), isEmpty);
  });

  test('rejects malformed nodes and missing or invalid images', () async {
    final image = Feature(
      origin: Offset.zero,
      size: const Size(8, 6),
      kind: FeatureKindImage('missing.png'),
    );
    final nodes = [image.toDataModel().toJson()];
    final payloads = [
      'not json',
      jsonEncode({
        'nodes': [
          {'type': 'unknown'},
        ],
        'images': {},
      }),
      jsonEncode({'nodes': nodes, 'images': {}}),
      jsonEncode({
        'nodes': nodes,
        'images': {'missing.png': '%%%'},
      }),
      jsonEncode({
        'nodes': nodes,
        'images': {
          'missing.png': base64Encode([1, 2, 3]),
        },
      }),
    ];
    for (final payload in payloads) {
      expect(await decodeNodesFromClipboard(payload, target), isNull);
    }
    expect(await targetDatabase.select(targetDatabase.images).get(), isEmpty);
    await expectLater(
      encodeNodesForClipboard(NodeFragment(nodes: [image], groups: []), source),
      throwsStateError,
    );
  });

  group('bindings', () {
    late Document document;
    late Feature circle;
    late Feature rect;
    late Feature line;

    setUp(() {
      document = Document();
      Feature shape(double x, FeatureKind kind) => document.addNode(
        Feature(origin: Offset(x, 0), size: const Size(100, 100), kind: kind),
      );
      circle = shape(0, FeatureKindCircle());
      rect = shape(300, FeatureKindRectangle());
      line = document.addNode(
        Feature(
          origin: const Offset(100, 50),
          size: Size.zero,
          kind: FeatureKindPolyline(
            const [Offset.zero, Offset(200, 0)],
            startBinding: NodeBinding(circle.id),
            endBinding: NodeBinding(rect.id),
          ),
        ),
      );
    });

    /// Copies [nodes], then pastes them into [document] the way paste does.
    Future<List<Node>> roundTrip(List<Node> nodes) async {
      final payload = await encodeNodesForClipboard(
        NodeFragment.copy(document, nodes.map((node) => node.id)),
        source,
      );
      final decoded = (await decodeNodesFromClipboard(payload, target))!;
      late InsertedCopies copies;
      History(document: document).run('Paste', (transaction) {
        copies = decoded.insertInto(transaction, index: document.nodes.length);
        retargetCopies(document, copies.copiesById);
      });
      return copies.topLevel.map(document.requireNodeById).toList();
    }

    test('a pasted line binds to the pasted shapes', () async {
      final [newCircle, newRect, newLine] = await roundTrip([
        circle,
        rect,
        line,
      ]);
      expect(newLine.references, [newCircle.id, newRect.id]);
      expect(newCircle.id, isNot(circle.id));
    });

    test('a line pasted alone keeps its shape and is unbound', () async {
      final newLine = (await roundTrip([line])).single as Feature;
      expect(newLine.references, isEmpty);
      expect((newLine.kind as FeatureKindPolyline).vertices(newLine), [
        const Offset(100, 50),
        const Offset(300, 50),
      ]);
    });
  });
}

Future<Uint8List> _testPng() async {
  final recorder = PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 8, 6),
    Paint()..color = const Color(0xFFFF0000),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(8, 6);
  final data = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}
