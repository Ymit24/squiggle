import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/layer_order_commands.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';

EditorContext makeContext() => EditorContext(
  document: Document.fromFeatures([
    for (var i = 0; i < 4; i++)
      Feature(
        origin: Offset(i * 10.0, 0),
        size: const Size(10, 10),
        kind: FeatureKindRectangle(),
      ),
  ]),
);

List<NodeId> order(EditorContext context) =>
    context.document.nodes.map((node) => node.id).toList();

void main() {
  test('each action preserves selection and supports undo/redo', () {
    for (final (action, expected) in [
      (LayerOrder.backward, [1, 0, 2, 3]),
      (LayerOrder.forward, [0, 2, 1, 3]),
      (LayerOrder.back, [1, 0, 2, 3]),
      (LayerOrder.front, [0, 2, 3, 1]),
    ]) {
      final context = makeContext();
      final original = order(context);
      context.selection.setSelection([original[1]]);
      expect(canReorderSelectedNodes(context, action), isTrue);
      reorderSelectedNodes(context, action);
      expect(order(context), [for (final index in expected) original[index]]);
      expect(context.selection.selectedNodeIds, [original[1]]);
      expect(context.history.canUndo, isTrue);
      context.undo();
      expect(order(context), original);
      context.redo();
      expect(order(context), [for (final index in expected) original[index]]);
      context.dispose();
    }
  });

  test('adjacent selected nodes move together in paint order', () {
    final context = makeContext();
    final original = order(context);
    context.selection.setSelection([original[2], original[1]]);
    reorderSelectedNodes(context, LayerOrder.forward);
    expect(order(context), [
      original[0],
      original[3],
      original[1],
      original[2],
    ]);
    reorderSelectedNodes(context, LayerOrder.back);
    expect(order(context), [
      original[1],
      original[2],
      original[0],
      original[3],
    ]);
    context.dispose();
  });

  test('members of a group reorder within the group', () {
    final context = makeContext();
    final nodes = context.document.nodes.toList();
    final group = context.document.addGroup(Group());
    for (final node in nodes.skip(1)) {
      node.groupId = group.id;
    }
    context.selection.setSelection([nodes[1].id]);
    reorderSelectedNodes(context, LayerOrder.front);
    expect(order(context), [
      nodes[0].id,
      nodes[2].id,
      nodes[3].id,
      nodes[1].id,
    ]);
    reorderSelectedNodes(context, LayerOrder.back);
    expect(order(context), [
      nodes[0].id,
      nodes[1].id,
      nodes[2].id,
      nodes[3].id,
    ]);
    expect(canReorderSelectedNodes(context, LayerOrder.back), isFalse);
    context.dispose();
  });

  test('a selected group moves as one block', () {
    final context = makeContext();
    final nodes = context.document.nodes.toList();
    final group = context.document.addGroup(Group());
    nodes[0].groupId = group.id;
    nodes[1].groupId = group.id;
    context.selection.setSelection([group.id]);
    reorderSelectedNodes(context, LayerOrder.forward);
    expect(order(context), [
      nodes[2].id,
      nodes[0].id,
      nodes[1].id,
      nodes[3].id,
    ]);
    reorderSelectedNodes(context, LayerOrder.front);
    expect(order(context), [
      nodes[2].id,
      nodes[3].id,
      nodes[0].id,
      nodes[1].id,
    ]);
    context.undo();
    context.undo();
    expect(order(context), [for (final node in nodes) node.id]);
    context.dispose();
  });

  test('boundary and invalid selections create no edit', () {
    final context = makeContext();
    final original = order(context);
    context.selection.setSelection([original.first]);
    expect(canReorderSelectedNodes(context, LayerOrder.backward), isFalse);
    reorderSelectedNodes(context, LayerOrder.backward);
    expect(context.history.canUndo, isFalse);
    context.selection.setSelection(original);
    expect(canReorderSelectedNodes(context, LayerOrder.front), isFalse);
    context.selection.setSelection([NodeId.newId(999)]);
    expect(canReorderSelectedNodes(context, LayerOrder.front), isFalse);
    context.dispose();
  });
}
