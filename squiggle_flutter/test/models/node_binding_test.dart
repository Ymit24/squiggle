import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/history/history.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_binding.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/services/duplicate_nodes.dart';

Feature _box(Offset origin, {FeatureKind? kind, double rotation = 0}) =>
    Feature(
      origin: origin,
      size: const Size(100, 100),
      kind: kind ?? FeatureKindRectangle(),
      rotation: rotation,
    );

Feature _line(List<Offset> points, {Node? start, Node? end}) => Feature(
  origin: points.first,
  size: Size.zero,
  kind: FeatureKindPolyline(
    [for (final point in points) point - points.first],
    startBinding: start == null ? null : NodeBinding(start.id),
    endBinding: end == null ? null : NodeBinding(end.id),
  ),
);

/// A 100 x 100 triangle with its apex at the top center.
FeatureKindPolyline _triangle() => FeatureKindPolyline(
  const [Offset(50, 0), Offset(100, 100), Offset(0, 100)],
  isClosed: true,
  strokeWidth: 0,
);

FeatureKindPolyline _kindOf(Node line) =>
    (line as Feature).kind as FeatureKindPolyline;

List<Offset> _points(Node line) => _kindOf(line).vertices(line as Feature);

Matcher _at(double x, double y) => isA<Offset>()
    .having((point) => point.dx, 'dx', closeTo(x, 1e-6))
    .having((point) => point.dy, 'dy', closeTo(y, 1e-6));

void main() {
  late Document document;
  late History history;
  late Feature left;
  late Feature right;

  setUp(() {
    document = Document();
    history = History(document: document);
    left = document.addNode(_box(Offset.zero));
    right = document.addNode(_box(const Offset(300, 0)));
  });

  Feature addLine(List<Offset> points, {Node? start, Node? end}) {
    final line = _line(points, start: start, end: end);
    history.run('Create', (transaction) => transaction.add(line));
    return line;
  }

  Feature connect() =>
      addLine(const [Offset(50, 50), Offset(350, 50)], start: left, end: right);

  void update(Feature node, void Function(Feature node) change) =>
      history.run('Change', (transaction) => transaction.update(node, change));

  group('following', () {
    test('bound ends sit on the facing outlines and follow targets', () {
      final line = connect();
      expect(_points(line), [_at(100, 50), _at(300, 50)]);

      update(right, (node) => node.origin = const Offset(300, 200));
      // Aimed at the other target's center, the end lands on the near edge.
      expect(_points(line).last, _at(300, 250 - 200 / 6));

      history.undo();
      expect(_points(line), [_at(100, 50), _at(300, 50)]);
      history.redo();
      expect(_points(line).last, _at(300, 250 - 200 / 6));
    });

    test('an end aims from its neighbouring point on longer lines', () {
      final line = addLine(const [
        Offset(50, -100),
        Offset(350, -100),
        Offset(350, 50),
      ], end: right);
      expect(_points(line), [_at(50, -100), _at(350, -100), _at(350, 0)]);
    });

    test('circles are met on the ellipse', () {
      final circle = document.addNode(
        _box(const Offset(300, 300), kind: FeatureKindCircle()),
      );
      final line = addLine(const [Offset.zero, Offset(350, 350)], end: circle);
      expect(
        (_points(line).last - const Offset(350, 350)).distance,
        closeTo(50, 1e-6),
      );
    });

    test('turning a target moves the end along its outline', () {
      final line = connect();
      update(right, (node) => node.rotateAround(node.center(), math.pi / 4));
      expect(_points(line).last, _at(350 - 50 * math.sqrt2, 50));
    });

    test('a turned line meets its targets and keeps its other points', () {
      final line = _line(const [
        Offset(50, -100),
        Offset(200, -200),
        Offset(350, -100),
      ], end: right);
      line.rotateAround(line.center(), math.pi / 6);
      history.run('Create', (transaction) => transaction.add(line));
      final before = _points(line);

      update(right, (node) => node.origin = const Offset(400, 100));
      final after = _points(line);
      expect(after[0], _at(before[0].dx, before[0].dy));
      expect(after[1], _at(before[1].dx, before[1].dy));
      final expected = right.outlinePointToward(before[1]);
      expect(after[2], _at(expected.dx, expected.dy));
    });

    test('edits that leave targets alone do not touch their lines', () {
      final line = _line(
        const [Offset(50, 50), Offset(350, 90)],
        start: left,
        end: right,
      );
      line.rotateAround(line.center(), 0.3);
      history.run('Create', (transaction) => transaction.add(line));
      final before = line.toDataModel();

      history.begin('Nothing');
      history.active
        ..settle()
        ..settle();
      history.commit();
      expect(line.toDataModel(), before);
      history.undo();
      expect(document.nodes, hasLength(2), reason: 'no extra undo entry');
    });
  });

  group('closed shapes', () {
    test('are met on their edges, also when turned', () {
      final triangle = document.addNode(
        _box(const Offset(300, 300), kind: _triangle()),
      );
      final line = addLine(const [
        Offset(350, 600),
        Offset(350, 350),
      ], end: triangle);
      expect(_points(line).last, _at(350, 400));

      update(triangle, (node) => node.rotateAround(node.center(), math.pi));
      expect(_points(line).last, _at(350, 400), reason: 'the apex');
    });

    test('concave ones facing away are met at their closest point', () {
      // A "C" open to the right, whose center lies in the gap.
      final shape = document.addNode(
        _box(
          const Offset(300, 300),
          kind: FeatureKindPolyline(
            const [
              Offset.zero,
              Offset(100, 0),
              Offset(100, 20),
              Offset(20, 20),
              Offset(20, 80),
              Offset(100, 80),
              Offset(100, 100),
              Offset(0, 100),
            ],
            isClosed: true,
            strokeWidth: 0,
          ),
        ),
      );
      final line = addLine(const [
        Offset(600, 340),
        Offset(350, 350),
      ], end: shape);
      expect(_points(line).last, _at(400, 320));
    });

    test('opening one releases its lines, closing a line drops its ends', () {
      final triangle = document.addNode(
        _box(const Offset(300, 300), kind: _triangle()),
      );
      final line = addLine(const [
        Offset(350, 600),
        Offset(350, 350),
      ], end: triangle);

      update(triangle, (node) => _kindOf(node).setClosed(node, false));
      expect(line.references, isEmpty);
      expect(_points(line).last, _at(350, 400));
      history.undo();
      expect(line.references, [triangle.id]);

      final bound = connect();
      update(bound, (node) => _kindOf(node).setClosed(node, true));
      expect(bound.references, isEmpty);
    });

    test('only open lines are not bind targets', () {
      expect(canBindTo(left), isTrue);
      expect(canBindTo(_box(Offset.zero, kind: _triangle())), isTrue);
      expect(canBindTo(_line(const [Offset.zero, Offset(9, 0)])), isFalse);
    });
  });

  group('deleting a target', () {
    test('leaves the line where it was, and undo reattaches it', () {
      final line = connect();
      history.run('Delete', (transaction) => transaction.removeAll([right.id]));
      expect(line.references, [left.id]);
      expect(_points(line), [_at(100, 50), _at(300, 50)]);

      history.undo();
      expect(line.references, [left.id, right.id]);
      final restored = document.featureById(right.id)!;
      update(restored, (node) => node.origin = const Offset(600, 0));
      expect(_points(line).last, _at(600, 50));
    });

    test('works for targets inside a deleted group', () {
      final group = document.addGroup(Group());
      right.groupId = group.id;
      document.addNode(_box(const Offset(300, 300))..groupId = group.id);
      final line = connect();
      history.run('Delete', (transaction) => transaction.removeAll([group.id]));
      expect(line.references, [left.id]);
      expect(_points(line), [_at(100, 50), _at(300, 50)]);
    });
  });

  test('bindings survive serialization and copying', () {
    final line = connect();
    for (final copy in [
      Feature.fromDataModel(line.toDataModel()),
      line.copyWith(),
    ]) {
      expect(copy.references, [left.id, right.id]);
    }
  });

  group('duplicates', () {
    List<Node> duplicate(List<NodeId> ids) {
      late List<NodeId> copies;
      history.run('Duplicate', (transaction) {
        copies = duplicateUnits(
          document: document,
          ids: ids,
          transaction: transaction,
          offset: const Offset(0, 1000),
        );
      });
      return copies.expand(document.nodesIn).toList();
    }

    test('of a line and its shapes are bound to each other', () {
      final line = connect();
      final copies = duplicate([left.id, line.id, right.id]);
      final lineCopy = copies.singleWhere((node) => node.references.isNotEmpty);
      expect(
        {...lineCopy.references, lineCopy.id},
        {for (final copy in copies) copy.id},
      );
      expect(_points(lineCopy), [_at(100, 1050), _at(300, 1050)]);
      expect(line.references, [left.id, right.id]);
    });

    test('of a group keep the bindings inside it', () {
      final line = connect();
      final group = document.addGroup(Group());
      for (final node in [left, right, line]) {
        node.groupId = group.id;
      }
      final copies = duplicate([group.id]);
      final [leftCopy, rightCopy, lineCopy] = copies;
      expect(lineCopy.references, [leftCopy.id, rightCopy.id]);
    });

    test('of a line alone are unbound where it was drawn', () {
      final copy = duplicate([connect().id]).single;
      expect(copy.references, isEmpty);
      expect(_points(copy), [_at(100, 1050), _at(300, 1050)]);
    });
  });
}
