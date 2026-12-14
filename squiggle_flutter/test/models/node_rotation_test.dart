import 'dart:math' as math;
import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/services/node_fragment.dart';

Feature _bar({double rotation = 0}) => Feature(
  origin: const Offset(0, 0),
  size: const Size(100, 20),
  kind: FeatureKindRectangle(),
  rotation: rotation,
);

void main() {
  const quarterTurn = math.pi / 2;

  group('Node rotation', () {
    test('world bounds follow the rotation but bounds stay unrotated', () {
      final bar = _bar(rotation: quarterTurn);

      expect(bar.bounds(), const Rect.fromLTWH(0, 0, 100, 20));
      final world = bar.worldBounds();
      expect(world.width, closeTo(20, 1e-9));
      expect(world.height, closeTo(100, 1e-9));
      expect(world.center.dx, closeTo(50, 1e-9));
      expect(world.center.dy, closeTo(10, 1e-9));
    });

    test('hit testing uses the rotated shape', () {
      final bar = _bar(rotation: quarterTurn);

      expect(bar.hitTest(const Offset(50, 50)), isTrue);
      expect(bar.hitTest(const Offset(50, -35)), isTrue);
      expect(bar.hitTest(const Offset(90, 10)), isFalse);
      expect(bar.hitTest(const Offset(10, 10)), isFalse);
    });

    test('marquee intersection uses the rotated shape', () {
      final bar = _bar(rotation: math.pi / 4);

      expect(bar.intersectsRect(const Rect.fromLTWH(45, 5, 10, 10)), isTrue);
      // Within the axis-aligned bounds of the turned bar, clear of the bar.
      final world = bar.worldBounds();
      expect(
        bar.intersectsRect(Rect.fromLTWH(world.left, world.top, 4, 4)),
        isFalse,
      );
    });

    test('rotateAround swings the center about the pivot', () {
      final bar = _bar();

      bar.rotateAround(const Offset(50, 110), quarterTurn);

      expect(bar.rotation, closeTo(quarterTurn, 1e-9));
      expect(bar.center().dx, closeTo(150, 1e-9));
      expect(bar.center().dy, closeTo(110, 1e-9));
    });

    test('rotation survives save, restore, and copy', () {
      final bar = _bar(rotation: 0.7);

      final saved = Feature.fromDataModel(
        data.Feature.fromJson(bar.toDataModel().toJson()),
      );
      final copy = bar.copyWith();
      final restored = _bar()..id = bar.id;
      restored.restoreFromDataModel(bar.toDataModel());
      final pasted = NodeFragment.fromJson(
        NodeFragment(nodes: [bar], groups: const []).toJson(),
      );

      expect(saved.rotation, 0.7);
      expect(copy.rotation, 0.7);
      expect(restored.rotation, 0.7);
      expect(pasted.nodes.single.rotation, 0.7);
    });

    test('unrotated documents omit rotation and still load', () {
      final json = _bar().toDataModel().toJson();

      expect(json.containsKey('rotation'), isFalse);
      expect(Feature.fromDataModel(data.Feature.fromJson(json)).rotation, 0);
    });

    test('polyline vertices and hit testing turn with the feature', () {
      final line = Feature(
        origin: const Offset(0, 0),
        size: const Size(100, 1),
        kind: FeatureKindPolyline([Offset.zero, const Offset(100, 0)]),
        rotation: quarterTurn,
      );
      line.size = line.bounds().size;
      final kind = line.kind as FeatureKindPolyline;

      final vertices = kind.vertices(line);

      expect(vertices.first.dx, closeTo(50, 1e-6));
      expect(vertices.first.dy, closeTo(-50, 1e-6));
      expect(line.hitTest(const Offset(50, 0)), isTrue);
      expect(line.hitTest(const Offset(0, 0)), isFalse);
    });

    test('moving a rotated polyline point keeps the other points in place', () {
      final line = Feature(
        origin: const Offset(0, 0),
        size: const Size(100, 1),
        kind: FeatureKindPolyline([Offset.zero, const Offset(100, 0)]),
        rotation: quarterTurn / 2,
      );
      final kind = line.kind as FeatureKindPolyline;
      final before = kind.vertices(line);

      kind.setPoint(line, 1, const Offset(120, 80));

      final after = kind.vertices(line);
      expect(after.first.dx, closeTo(before.first.dx, 1e-6));
      expect(after.first.dy, closeTo(before.first.dy, 1e-6));
      expect(after.last.dx, closeTo(120, 1e-6));
      expect(after.last.dy, closeTo(80, 1e-6));
    });

    test('frameOf is the node frame alone and the union for several', () {
      final turned = _bar(rotation: 0.4);
      final other = Feature(
        origin: const Offset(300, 0),
        size: const Size(10, 10),
        kind: FeatureKindRectangle(),
      );

      expect(Node.frameOf([turned]).rotation, 0.4);
      expect(Node.frameOf([turned, other]).rotation, 0);
      expect(
        Node.frameOf([turned, other]).rect,
        Node.boundsOf([turned, other]),
      );
    });
  });
}
