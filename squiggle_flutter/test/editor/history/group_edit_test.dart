import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';

void main() {
  test('group, move a member, ungroup, and replay all three', () {
    final a = rect(1, const Offset(20, 30));
    final untouched = rect(2);
    final b = rect(3, const Offset(40, 50));
    final doc = Document.fromFeatures([a, untouched, b]);

    final grouping = DocumentTransaction(document: doc, label: 'Group');
    final group = grouping.addGroup(Group());
    grouping.update(a, (node) => node.groupId = group.id);
    grouping.update(b, (node) => node.groupId = group.id);
    final grouped = grouping.commit()!;
    // The group sits where its top-most member was, members contiguous.
    expect(ids(doc), [untouched.id, a.id, b.id]);

    final move = DocumentTransaction(document: doc, label: 'Move');
    move.update(a, (node) => node.origin = const Offset(90, 90));
    final moved = move.commit()!;

    final ungroup = DocumentTransaction(document: doc, label: 'Ungroup');
    for (final node in [a, b]) {
      ungroup.update(node, (node) => node.groupId = null);
    }
    final ungrouped = ungroup.commit()!;
    expect(doc.groupById(group.id), isNull);

    for (var cycle = 0; cycle < 2; cycle++) {
      ungrouped.undo(doc);
      expect(doc.groupById(group.id), isNotNull);
      expect(a.groupId, group.id);
      moved.undo(doc);
      expect(a.origin, const Offset(20, 30));
      grouped.undo(doc);
      expect(ids(doc), [a.id, untouched.id, b.id]);
      expect(doc.groupById(group.id), isNull);
      expect(a.groupId, isNull);
      grouped.redo(doc);
      moved.redo(doc);
      expect(a.origin, const Offset(90, 90));
      ungrouped.redo(doc);
      expect(doc.groupById(group.id), isNull);
      expect(a.groupId, isNull);
    }
  });

  test('cancelling restores group records, membership and order', () {
    final a = rect(1), b = rect(2), c = rect(3);
    final doc = Document.fromFeatures([a, b, c]);
    final outer = doc.addGroup(Group());
    final other = doc.addGroup(Group());
    a.groupId = outer.id;
    b.groupId = outer.id;
    final edit = DocumentTransaction(document: doc, label: 'Group');
    final inner = edit.addGroup(Group(groupId: outer.id));
    edit.update(b, (node) => node.groupId = inner.id);
    outer.groupId = other.id;
    edit.reorder([c.id, b.id, a.id]);

    edit.cancel();

    expect(doc.groupById(inner.id), isNull);
    expect(outer.groupId, isNull);
    expect(b.groupId, outer.id);
    expect(ids(doc), [a.id, b.id, c.id]);
  });

  test(
    'removing a group removes everything inside it, and undo restores it',
    () {
      final a = rect(1), b = rect(2), c = rect(3);
      final doc = Document.fromFeatures([a, b, c]);
      final outer = doc.addGroup(Group());
      final inner = doc.addGroup(Group(groupId: outer.id));
      a.groupId = outer.id;
      b.groupId = inner.id;
      final before = doc.toDataModel();

      final delete = DocumentTransaction(document: doc, label: 'Delete');
      delete.removeAll([outer.id]);
      final removed = delete.commit()!;
      expect(ids(doc), [c.id]);
      expect(doc.groups, isEmpty);

      removed.undo(doc);
      expect(doc.toDataModel().nodes, before.nodes);
      expect(doc.toDataModel().groups, unorderedEquals(before.groups));
      removed.redo(doc);
      expect(ids(doc), [c.id]);
    },
  );

  test('commits keep each group contiguous in paint order', () {
    final a = rect(1), b = rect(2), c = rect(3), d = rect(4);
    final doc = Document.fromFeatures([a, b, c, d]);
    final edit = DocumentTransaction(document: doc, label: 'Group');
    final group = edit.addGroup(Group());
    edit.update(a, (node) => node.groupId = group.id);
    edit.update(c, (node) => node.groupId = group.id);
    final change = edit.commit()!;

    expect(ids(doc), [b.id, a.id, c.id, d.id]);
    change.undo(doc);
    expect(ids(doc), [a.id, b.id, c.id, d.id]);
  });

  test('failed capture leaves edit open and cancellable', () {
    final node = FailingFeature();
    final doc = Document()..addNode(node);
    final edit = DocumentTransaction(document: doc, label: 'Move');
    edit.watch([node]);
    node.origin = const Offset(5, 5);
    node.fail = true;
    expect(edit.commit, throwsStateError);
    edit.cancel();
    expect(node.origin, Offset.zero);
  });

  test('rejects foreign nodes and ids already used by nodes or groups', () {
    final doc = Document()..addGroup(Group(id: NodeId.newId(9)));
    final edit = DocumentTransaction(document: doc, label: 'Edit');
    expect(() => edit.watch([rect(1)]), throwsArgumentError);
    expect(() => doc.addNode(rect(9)), throwsArgumentError);
    expect(() => doc.addGroup(Group(id: NodeId.newId(9))), throwsArgumentError);
    expect(doc.generateId().value, greaterThan(9));
  });
}

List<NodeId> ids(Document document) => [
  for (final node in document.nodes) node.id,
];

Feature rect([int id = 0, Offset origin = Offset.zero]) => Feature(
  id: NodeId.newId(id),
  origin: origin,
  size: const Size(10, 10),
  kind: FeatureKindRectangle(),
);

class FailingFeature extends Feature {
  FailingFeature()
    : super(
        origin: Offset.zero,
        size: const Size(10, 10),
        kind: FeatureKindRectangle(),
      );
  bool fail = false;
  @override
  data.Feature toDataModel() {
    if (fail) throw StateError('Capture failed');
    return super.toDataModel();
  }
}
