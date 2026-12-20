import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';

void main() {
  // outer { a, inner { b, c } }, d
  late Document doc;
  late Group outer, inner;
  late Feature a, b, c, d;

  setUp(() {
    doc = Document();
    outer = doc.addGroup(Group());
    inner = doc.addGroup(Group(groupId: outer.id));
    a = doc.addNode(rect(const Rect.fromLTWH(0, 0, 10, 10), outer.id));
    b = doc.addNode(rect(const Rect.fromLTWH(20, 0, 10, 10), inner.id));
    c = doc.addNode(rect(const Rect.fromLTWH(40, 30, 10, 10), inner.id));
    d = doc.addNode(rect(const Rect.fromLTWH(100, 100, 10, 10)));
  });

  test('ancestry and membership follow groupIds', () {
    expect(doc.ancestorsOf(b.id), [inner, outer]);
    expect(doc.isWithin(b.id, outer.id), isTrue);
    expect(doc.isWithin(d.id, outer.id), isFalse);
    expect(doc.isWithin(d.id, null), isTrue);
    expect(doc.memberOf(b.id, null), outer.id);
    expect(doc.memberOf(b.id, outer.id), inner.id);
    expect(doc.memberOf(b.id, inner.id), b.id);
    expect(doc.memberOf(d.id, outer.id), isNull);
    expect(doc.membersOf(null), [outer.id, d.id]);
    expect(doc.membersOf(outer.id), [a.id, inner.id]);
  });

  test('a group stands for its nodes at any depth, in world space', () {
    expect(doc.nodesIn(outer.id), [a, b, c]);
    expect(doc.nodesIn(d.id), [d]);
    expect(doc.nodesIn(NodeId.newId(999)), isEmpty);
    expect(doc.boundsOf(outer.id), const Rect.fromLTWH(0, 0, 50, 40));
    expect(doc.boundsOf(inner.id), const Rect.fromLTWH(20, 0, 30, 40));
  });

  test('commonGroupOf finds the innermost group holding every id', () {
    expect(doc.commonGroupOf([b.id, c.id]), inner.id);
    expect(doc.commonGroupOf([a.id, b.id]), outer.id);
    expect(doc.commonGroupOf([a.id, d.id]), isNull);
  });

  test('new members of a group are inserted just above it', () {
    expect(doc.insertionIndexIn(inner.id), 3);
    expect(doc.insertionIndexIn(outer.id), 3);
    expect(doc.insertionIndexIn(null), 4);
  });

  test('normalize drops empty groups and makes groups contiguous', () {
    final empty = doc.addGroup(Group());
    doc.reorder([b.id, d.id, a.id, c.id]);

    doc.normalize();

    expect(doc.groupById(empty.id), isNull);
    // d stays below outer, whose top-most node was c; inner follows a.
    expect(doc.nodes, [d, a, b, c]);
  });

  test('normalize dissolves groups left with one member', () {
    final regrouped = <Object>[];
    c.groupId = null;

    doc.normalize(beforeRegroup: regrouped.add);

    // inner's last member joins outer.
    expect(doc.groupById(inner.id), isNull);
    expect(b.groupId, outer.id);
    expect(regrouped, [b]);

    // Dissolving an empty group leaves outer with one member, so it follows.
    doc
      ..addGroup(Group(groupId: outer.id))
      ..removeAll([a.id])
      ..normalize(beforeRegroup: regrouped.add);
    expect(doc.groups, isEmpty);
    expect(b.groupId, isNull);
    expect(regrouped, [b, b]);
  });

  test('removeAll takes a group and everything inside it', () {
    doc.removeAll([outer.id]);

    expect(doc.nodes, [d]);
    expect(doc.groups, isEmpty);
  });

  test('round trips through the data model', () {
    final loaded = Document.fromDataModel(doc.toDataModel());

    expect(loaded.toDataModel().nodes, doc.toDataModel().nodes);
    expect(loaded.groupById(outer.id), isNotNull);
    expect(loaded.groupById(inner.id)!.groupId, outer.id);
  });

  test('loading repairs missing groups and membership cycles', () {
    final loaded = Document.fromDataModel(
      data.Document(
        nodes: [
          rect(Rect.zero, NodeId.newId(50)).toDataModel(),
          rect(Rect.zero, NodeId.newId(2)).toDataModel(),
        ],
        groups: const [
          data.Group(id: 2, groupId: 3),
          data.Group(id: 3, groupId: 2),
        ],
      ),
    );

    // Breaking the cycle leaves each group one member, so both dissolve.
    expect(loaded.groups, isEmpty);
    expect(loaded.nodes.map((node) => node.groupId), [null, null]);
  });

  test('version 2 nested groups load flat in world space', () {
    final loaded = data.Document.fromJson({
      'version': 2,
      'name': 'Old',
      'nodes': [
        {
          'type': 'group',
          'id': 1,
          'originX': 100.0,
          'originY': 200.0,
          'children': [
            rect(const Rect.fromLTWH(10, 20, 5, 5)).toDataModel().toJson(),
            {
              'type': 'group',
              'id': 3,
              'originX': 1.0,
              'originY': 2.0,
              'children': [
                rect(const Rect.fromLTWH(0, 0, 5, 5)).toDataModel().toJson(),
              ],
            },
          ],
        },
      ],
    });

    expect(loaded.groups, const [
      data.Group(id: 1),
      data.Group(id: 3, groupId: 1),
    ]);
    expect(
      [
        for (final node in loaded.nodes)
          (node.originX, node.originY, node.groupId),
      ],
      [(110.0, 220.0, 1), (101.0, 202.0, 3)],
    );
  });
}

Feature rect(Rect bounds, [NodeId? groupId]) => Feature(
  origin: bounds.topLeft,
  size: bounds.size,
  groupId: groupId,
  kind: FeatureKindRectangle(),
);
