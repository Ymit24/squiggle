import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/widgets/context_menu.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';

import 'context_menu_grouping_test.dart' show openMenu, menuItem;

EditorContext layoutContext() => EditorContext(
  document: Document.fromFeatures([
    for (final origin in [
      Offset.zero,
      const Offset(30, 20),
      const Offset(100, 100),
    ])
      Feature(
        origin: origin,
        size: const Size(10, 10),
        kind: FeatureKindRectangle(),
      ),
  ]),
);

void main() {
  testWidgets('align needs two nodes and distribute needs three', (
    tester,
  ) async {
    final context = layoutContext();
    addTearDown(context.dispose);
    context.selection.setSelection(
      context.document.nodes.take(2).map((node) => node.id),
    );
    await openMenu(tester, context);
    for (final label in [
      'Left',
      'Center',
      'Right',
      'Top',
      'Middle',
      'Bottom',
    ]) {
      expect(menuItem(tester, label).onPressed, isNotNull);
    }
    for (final label in ['Horizontally', 'Vertically']) {
      expect(menuItem(tester, label).onPressed, isNull);
    }
    await tester.tap(find.text('Horizontally'));
    await tester.pumpAndSettle();
    expect(find.byType(ContextMenu), findsOneWidget);
    expect(context.history.canUndo, isFalse);
  });

  testWidgets('menu scrolls to Delete on a short viewport', (tester) async {
    final context = layoutContext();
    addTearDown(context.dispose);
    context.selection.setSelection(
      context.document.nodes.map((node) => node.id),
    );
    await openMenu(tester, context);
    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(context.document.nodes, isEmpty);
    expect(find.byType(ContextMenu), findsNothing);
  });

  testWidgets('missing nodes do not count toward layout', (tester) async {
    final context = layoutContext();
    addTearDown(context.dispose);
    context.selection.setSelection([
      context.document.nodes.first.id,
      NodeId.newId(999),
    ]);
    await openMenu(tester, context);
    for (final label in ['Left', 'Horizontally']) {
      expect(menuItem(tester, label).onPressed, isNull);
    }
  });

  testWidgets('a group aligns as one box with nodes outside it', (
    tester,
  ) async {
    final context = layoutContext();
    addTearDown(context.dispose);
    final nodes = context.document.nodes.toList();
    final group = context.document.addGroup(Group());
    nodes[1].groupId = group.id;
    nodes[2].groupId = group.id;
    context.selection.setSelection([group.id, nodes[0].id]);
    await openMenu(tester, context);
    expect(menuItem(tester, 'Horizontally').onPressed, isNull);
    await tester.tap(find.text('Right'));
    await tester.pumpAndSettle();
    // The group's right edge is already the union's; node 0 moves to it.
    expect(nodes.map((node) => node.origin), [
      const Offset(100, 0),
      const Offset(30, 20),
      const Offset(100, 100),
    ]);
  });

  for (final (_, action, expected) in [
    ('Align', 'Left', [Offset.zero, const Offset(0, 20), const Offset(0, 100)]),
    (
      'Distribute',
      'Horizontally',
      [Offset.zero, const Offset(50, 20), const Offset(100, 100)],
    ),
    (
      'Distribute',
      'Vertically',
      [Offset.zero, const Offset(30, 50), const Offset(100, 100)],
    ),
  ]) {
    testWidgets('$action on group members closes menu and supports undo/redo', (
      tester,
    ) async {
      final context = layoutContext();
      addTearDown(context.dispose);
      final nodes = context.document.nodes.toList();
      final group = context.document.addGroup(Group());
      for (final node in nodes) {
        node.groupId = group.id;
      }
      context.selection.setSelection(nodes.reversed.map((node) => node.id));
      final selectedIds = context.selection.selectedNodeIds;
      final before = context.document.toDataModel().nodes;
      await openMenu(tester, context);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(find.byType(ContextMenu), findsNothing);
      expect(nodes.map((node) => node.origin), expected);
      expect(context.selection.selectedNodeIds, selectedIds);
      final after = context.document.toDataModel().nodes;
      context.undo();
      expect(context.document.toDataModel().nodes, before);
      expect(context.history.canUndo, isFalse);
      context.redo();
      expect(context.document.toDataModel().nodes, after);
    });
  }
}
