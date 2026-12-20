import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/widgets/context_menu.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/widgets/squiggle_menu_item.dart';

import '../../tools/select_tool/select_tool_test_harness.dart';

Future<void> openMenu(WidgetTester tester, EditorContext context) async {
  tester.view.physicalSize = const Size(1000, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final images = ImageRepository();
  addTearDown(images.dispose);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      home: const Scaffold(body: Text('Editor')),
    ),
  );
  navigator.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: Stack(
          children: [
            ContextMenu(
              localScreenPosition: const Offset(20, 20),
              editorContext: context,
              imageRepository: images,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

SquiggleMenuItem menuItem(WidgetTester tester, String label) =>
    tester.widget<SquiggleMenuItem>(
      find.byWidgetPredicate(
        (widget) => widget is SquiggleMenuItem && widget.label == label,
      ),
    );

List<NodeId> ids(Document document) =>
    document.nodes.map((node) => node.id).toList();

void main() {
  testWidgets('menu groups members of a group in place with undo/redo', (
    tester,
  ) async {
    final context = SelectToolTestHarness.defaultContext();
    final document = context.document;
    final [first, second] = document.nodes.toList();
    final middle = document.addNode(
      second.copyWith(id: noId, origin: const Offset(150, 20)),
      index: 1,
    );
    final parent = document.addGroup(Group());
    for (final node in document.nodes) {
      node.groupId = parent.id;
    }
    context.selection.setSelection([second.id, first.id]);
    final before = document.toDataModel();
    final bounds = [first.bounds(), second.bounds()];

    await openMenu(tester, context);
    expect(menuItem(tester, 'Group').onPressed, isNotNull);
    expect(menuItem(tester, 'Group').shortcut, '⌘G');
    expect(menuItem(tester, 'Ungroup').onPressed, isNull);
    await tester.tap(find.text('Group'));
    await tester.pumpAndSettle();
    expect(find.byType(ContextMenu), findsNothing);
    expect(find.text('Editor'), findsOneWidget);

    final group = document.groupById(context.selection.selectedNodeIds.single)!;
    expect(group.groupId, parent.id);
    expect([first.groupId, second.groupId], [group.id, group.id]);
    expect(middle.groupId, parent.id);
    // The new group sits where its top-most member was.
    expect(ids(document), [middle.id, first.id, second.id]);
    expect([first.bounds(), second.bounds()], bounds);
    final grouped = document.toDataModel();
    context.history.undo();
    expect(document.toDataModel().nodes, before.nodes);
    expect(document.groups.map((group) => group.id), [parent.id]);
    expect(context.history.canUndo, isFalse);
    context.history.redo();
    expect(document.toDataModel().nodes, grouped.nodes);
  });

  testWidgets('menu ungroups selected groups and keeps other units selected', (
    tester,
  ) async {
    final context = SelectToolTestHarness.defaultContext();
    final document = context.document;
    final [first, second] = document.nodes.toList();
    final middle = document.addNode(
      second.copyWith(id: noId, origin: const Offset(150, 20)),
      index: 1,
    );
    final parent = document.addGroup(Group());
    final firstGroup = document.addGroup(Group(groupId: parent.id));
    final secondGroup = document.addGroup(Group(groupId: parent.id));
    first.groupId = firstGroup.id;
    middle.groupId = parent.id;
    second.groupId = secondGroup.id;
    context.selection.setSelection([secondGroup.id, middle.id, firstGroup.id]);
    final before = document.toDataModel();
    final bounds = [first.bounds(), second.bounds()];

    await openMenu(tester, context);
    expect(menuItem(tester, 'Ungroup').onPressed, isNotNull);
    expect(menuItem(tester, 'Ungroup').shortcut, '⇧⌘G');
    await tester.tap(find.text('Ungroup'));
    await tester.pumpAndSettle();
    expect(find.byType(ContextMenu), findsNothing);
    expect(document.groups.map((group) => group.id), [parent.id]);
    expect(
      [first, middle, second].map((node) => node.groupId),
      everyElement(parent.id),
    );
    expect(ids(document), [first.id, middle.id, second.id]);
    expect([first.bounds(), second.bounds()], bounds);
    expect(context.selection.selectedNodeIds, [second.id, middle.id, first.id]);
    context.history.undo();
    expect(document.toDataModel().nodes, before.nodes);
    expect(document.groups, hasLength(3));
    expect(context.history.canUndo, isFalse);
  });

  testWidgets('nodes from different groups group at their common parent', (
    tester,
  ) async {
    final context = SelectToolTestHarness.defaultContext();
    final document = context.document;
    final [first, second] = document.nodes.toList();
    final old = document.addGroup(Group());
    first.groupId = old.id;
    context.selection.setSelection([first.id, second.id]);

    await openMenu(tester, context);
    await tester.tap(find.text('Group'));
    await tester.pumpAndSettle();

    final group = document.groupById(context.selection.selectedNodeIds.single)!;
    expect(group.groupId, isNull);
    expect([first.groupId, second.groupId], [group.id, group.id]);
    // The old group lost its only member.
    expect(document.groupById(old.id), isNull);
  });

  testWidgets('empty selection omits grouping actions', (tester) async {
    final context = SelectToolTestHarness.defaultContext();
    addTearDown(context.dispose);
    await openMenu(tester, context);
    expect(find.text('Group'), findsNothing);
    expect(find.text('Ungroup'), findsNothing);
  });

  for (final selection in ['single', 'missing nodes']) {
    testWidgets('$selection disables grouping actions', (tester) async {
      final context = SelectToolTestHarness.defaultContext();
      final document = context.document;
      context.selection.setSelection(switch (selection) {
        'single' => [document.nodes.first.id],
        _ => [NodeId.newId(998), NodeId.newId(999)],
      });
      final before = document.toDataModel().nodes;
      await openMenu(tester, context);
      expect(menuItem(tester, 'Group').onPressed, isNull);
      expect(menuItem(tester, 'Ungroup').onPressed, isNull);
      await tester.tap(find.text('Group'));
      await tester.tap(find.text('Ungroup'));
      await tester.pumpAndSettle();
      expect(find.byType(ContextMenu), findsOneWidget);
      expect(document.toDataModel().nodes, before);
      expect(context.history.canUndo, isFalse);
    });
  }

  testWidgets('a single group enables Ungroup but not Group', (tester) async {
    final context = SelectToolTestHarness.defaultContext();
    final document = context.document;
    final group = document.addGroup(Group());
    for (final node in document.nodes) {
      node.groupId = group.id;
    }
    context.selection.setSelection([group.id]);
    await openMenu(tester, context);
    expect(menuItem(tester, 'Group').onPressed, isNull);
    expect(menuItem(tester, 'Ungroup').onPressed, isNotNull);
    expect(menuItem(tester, 'Select Parent Group').onPressed, isNull);
  });

  testWidgets('Select Parent Group steps out of the entered group', (
    tester,
  ) async {
    final context = SelectToolTestHarness.defaultContext();
    final document = context.document;
    final group = document.addGroup(Group());
    for (final node in document.nodes) {
      node.groupId = group.id;
    }
    context.selection
      ..enterGroup(group.id)
      ..setSelection([document.nodes.first.id]);
    await openMenu(tester, context);
    await tester.tap(find.text('Select Parent Group'));
    await tester.pumpAndSettle();
    expect(context.selection.selectedNodeIds, [group.id]);
    expect(context.selection.enteredGroupId, isNull);
  });
}
