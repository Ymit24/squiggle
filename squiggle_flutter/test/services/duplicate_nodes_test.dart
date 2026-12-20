import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/services/duplicate_nodes.dart';

import '../tools/select_tool/select_tool_test_harness.dart';

Feature rectangle(Offset origin, [NodeId? groupId]) => Feature(
  origin: origin,
  size: const Size(40, 60),
  groupId: groupId,
  kind: FeatureKindRectangle(fillColor: const Color(0xFF123456)),
);

void main() {
  test('duplicates each unit just above it, in its group, as one edit', () {
    // parent { nested { first, beside }, second }, other
    final document = Document();
    final parent = document.addGroup(Group());
    final nested = document.addGroup(Group(groupId: parent.id));
    final first = document.addNode(rectangle(const Offset(10, 20), nested.id));
    final beside = document.addNode(rectangle(const Offset(60, 20), nested.id));
    final second = document.addNode(
      rectangle(const Offset(100, 200), parent.id),
    );
    final other = document.addNode(rectangle(const Offset(500, 0)));
    final context = EditorContext(document: document);
    final before = document.toDataModel().toJson();
    context.selection.setSelection([second.id, nested.id]);

    expect(duplicateSelectedNodes(context), isTrue);

    final copies = context.selection.selectedNodeIds;
    expect(copies, hasLength(2));
    final nestedCopy = document.groupById(
      copies.firstWhere((id) => document.groupById(id) != null),
    )!;
    final secondCopy = document.nodeById(
      copies.firstWhere((id) => document.nodeById(id) != null),
    )!;
    final [firstCopy as Feature, besideCopy] = document.nodesIn(nestedCopy.id);
    expect(nestedCopy.groupId, parent.id);
    expect(secondCopy.groupId, parent.id);
    expect(firstCopy.origin, first.origin + const Offset(64, 64));
    expect(firstCopy.kind.toDataModel(), first.kind.toDataModel());
    expect(document.nodes, [
      first,
      beside,
      firstCopy,
      besideCopy,
      second,
      secondCopy,
      other,
    ]);
    final after = document.toDataModel().toJson();

    context.undo();
    expect(document.toDataModel().toJson(), before);
    expect(context.history.canUndo, isFalse);
    context.redo();
    expect(document.toDataModel().toJson(), after);
  });

  test('empty and stale selections are no-ops', () {
    final document = Document()..addNode(rectangle(Offset.zero));
    final context = EditorContext(document: document);
    final before = document.toDataModel().toJson();
    for (final ids in [
      <NodeId>[],
      [NodeId.newId(999)],
    ]) {
      context.selection.setSelection(ids);
      expect(canDuplicateSelectedNodes(context), isFalse);
      expect(duplicateSelectedNodes(context), isFalse);
      expect(document.toDataModel().toJson(), before);
      expect(context.history.canUndo, isFalse);
    }
  });

  test('command cancels an active move before copying original positions', () {
    final harness = SelectToolTestHarness();
    final original = harness.context.document.nodes.first;
    harness.pointerDown(const Offset(50, 50));
    harness.pointerMove(const Offset(70, 80));
    expect(original.origin, const Offset(20, 30));

    expect(duplicateSelectedNodes(harness.context), isTrue);
    expect(original.origin, Offset.zero);
    final copy = harness.context.document.nodeById(
      harness.context.selection.selectedNodeIds.single,
    )!;
    expect(copy.origin, const Offset(64, 64));
    harness.pointerUp(const Offset(70, 80));
    harness.context.undo();
    expect(harness.context.document.nodes, hasLength(2));
    expect(harness.context.history.canUndo, isFalse);
  });
}
