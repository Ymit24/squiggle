import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/services/node_fragment.dart';

Feature rectangle([NodeId? groupId]) => Feature(
  origin: const Offset(10, 20),
  size: const Size(40, 60),
  groupId: groupId,
  kind: FeatureKindRectangle(),
);

void main() {
  test('copies keep structure, and detaching forgets outside parents', () {
    final document = Document();
    final outside = document.addGroup(Group());
    final group = document.addGroup(Group(groupId: outside.id));
    final inside = document.addNode(rectangle(group.id));
    document.addNode(rectangle(outside.id));

    final fragment = NodeFragment.copy(document, [group.id]);
    expect(fragment.nodes.single.id, inside.id);
    expect(fragment.groups.single.groupId, outside.id);

    final detached = fragment.detached();
    expect(detached.groups.single.groupId, isNull);
    expect(detached.nodes.single.groupId, group.id);
    expect(fragment.groups.single.groupId, outside.id);
  });

  test('inserting gives fresh ids and puts top-level copies in the parent', () {
    final source = Document();
    final group = source.addGroup(Group());
    source
      ..addNode(rectangle(group.id))
      ..addNode(rectangle(group.id))
      ..addNode(rectangle());
    final fragment = NodeFragment.copy(source, [
      group.id,
      source.nodes.last.id,
    ]).detached();

    final target = Document()..addNode(rectangle());
    final scope = target.addGroup(Group());
    target.nodes.single.groupId = scope.id;
    final edit = DocumentTransaction(document: target, label: 'Paste');
    final (:topLevel, :copiesById) = fragment.insertInto(
      edit,
      index: 1,
      parent: scope.id,
      offset: const Offset(5, 5),
    );
    edit.commit();

    expect(topLevel, hasLength(2));
    expect(copiesById, hasLength(3));
    final groupCopy = target.groups.firstWhere((g) => g.id != scope.id);
    expect(groupCopy.id, isNot(group.id));
    expect(groupCopy.groupId, scope.id);
    expect(target.nodes.map((node) => node.groupId), [
      scope.id,
      groupCopy.id,
      groupCopy.id,
      scope.id,
    ]);
    expect(target.nodes[1].origin, const Offset(15, 25));
  });
}
