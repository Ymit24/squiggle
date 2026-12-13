import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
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
    final outer = Group(id: NodeId.newId(10), name: 'Outer');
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
        image.copyWith(id: NodeId.newId(13))..groupId = outer.id,
      ],
      groups: [outer, nested],
    );
    final before = fragment.toJson();
    final payload = await encodeNodesForClipboard(fragment, source);
    expect((jsonDecode(payload) as Map)['images'], hasLength(1));
    final decoded = (await decodeNodesFromClipboard(payload, target))!;
    final [first, second] = decoded.nodes.cast<Feature>();
    final firstKind = first.kind as FeatureKindImage;
    final secondKind = second.kind as FeatureKindImage;

    expect(decoded.groups.map((group) => (group.id, group.groupId)), [
      (outer.id, null),
      (nested.id, outer.id),
    ]);
    expect(decoded.groups.first.name, 'Outer');
    expect([first.groupId, second.groupId], [nested.id, outer.id]);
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
          'children': [child.toDataModel().toJson()],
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
    expect(decoded.nodes.single.origin, const Offset(105, 207));
    expect(decoded.nodes.single.groupId, NodeId.newId(1));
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
