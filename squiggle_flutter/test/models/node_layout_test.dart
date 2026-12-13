import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/node_layout.dart';

void main() {
  Rect box(double left, double top, [double size = 10]) =>
      Rect.fromLTWH(left, top, size, size);

  test('centering preserves relative positions and IDs', () {
    final first = Feature(
      id: NodeId.newId(2),
      origin: const Offset(105, 210),
      size: const Size(20, 30),
      kind: FeatureKindRectangle(),
    );
    final second = Feature(
      id: NodeId.newId(3),
      origin: const Offset(200, 300),
      size: const Size(40, 50),
      kind: FeatureKindCircle(),
    );
    final nodes = <Node>[first, second];
    final relativeOffset = second.origin - first.origin;

    centerNodesAt(nodes, const Offset(500, 400));

    expect(Node.boundsOf(nodes).center, const Offset(500, 400));
    expect(second.origin - first.origin, relativeOffset);
    expect(first.id, NodeId.newId(2));
    expect(second.id, NodeId.newId(3));
  });

  group('alignmentDeltas', () {
    test('does nothing for fewer than two boxes', () {
      expect(alignmentDeltas([box(0, 0)], NodeAlignment.left), [Offset.zero]);
    });

    test('aligns left edges to the union', () {
      expect(
        alignmentDeltas([
          box(0, 0),
          box(30, 5),
          box(10, 20),
        ], NodeAlignment.left),
        [Offset.zero, const Offset(-30, 0), const Offset(-10, 0)],
      );
    });

    test('aligns centers horizontally, treating each box as one unit', () {
      expect(
        alignmentDeltas([
          box(0, 0),
          const Rect.fromLTWH(40, 0, 30, 10),
        ], NodeAlignment.centerHorizontal),
        [const Offset(30, 0), const Offset(-20, 0)],
      );
    });
  });

  group('distributionDeltas', () {
    test('does nothing for fewer than three boxes', () {
      expect(
        distributionDeltas([
          box(0, 0),
          box(20, 0),
        ], NodeDistribution.horizontal),
        [Offset.zero, Offset.zero],
      );
    });

    test('spaces boxes evenly horizontally, whatever their order', () {
      expect(
        distributionDeltas([
          box(100, 0),
          box(0, 0),
          box(30, 0),
        ], NodeDistribution.horizontal),
        [Offset.zero, Offset.zero, const Offset(20, 0)],
      );
    });

    test('spaces boxes evenly vertically', () {
      expect(
        distributionDeltas([
          box(0, 0),
          box(0, 30),
          box(0, 100),
        ], NodeDistribution.vertical),
        [Offset.zero, const Offset(0, 20), Offset.zero],
      );
    });
  });
}
