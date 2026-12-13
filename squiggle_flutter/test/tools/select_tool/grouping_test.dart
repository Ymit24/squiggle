import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

import 'select_tool_test_harness.dart';

/// Groups the harness's two rectangles, at (0, 0) and (200, 0).
Group _groupAll(SelectToolTestHarness harness) {
  final document = harness.context.document;
  final group = document.addGroup(Group());
  for (final node in document.nodes) {
    node.groupId = group.id;
  }
  return group;
}

Future<void> _withKeys(
  WidgetTester tester,
  List<LogicalKeyboardKey> keys,
  void Function() body,
) async {
  for (final key in keys) {
    await tester.sendKeyDownEvent(key);
  }
  try {
    body();
  } finally {
    for (final key in keys.reversed) {
      await tester.sendKeyUpEvent(key);
    }
  }
}

void main() {
  test('click and marquee select a group rather than its members', () {
    final harness = SelectToolTestHarness();
    final document = harness.context.document;
    final group = _groupAll(harness);
    final before = document.toDataModel();

    harness.click(const Offset(250, 50));
    expect(harness.context.selection.selectedNodeIds, [group.id]);
    harness.context.selection.clearSelection();
    harness.pointerDown(const Offset(240, -20));
    harness.pointerMove(const Offset(260, 60));
    harness.pointerUp(const Offset(260, 60));
    expect(harness.context.selection.selectedNodeIds, [group.id]);

    expect(harness.keyDown(LogicalKeyboardKey.delete), isTrue);
    expect(document.nodes, isEmpty);
    expect(document.groups, isEmpty);
    expect(harness.context.selection.selectedNodeIds, isEmpty);
    harness.context.history.undo();
    expect(document.toDataModel().nodes, before.nodes);
    expect(document.toDataModel().groups, before.groups);
  });

  for (final modifier in [
    LogicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.metaLeft,
  ]) {
    testWidgets(
      '${modifier.keyLabel}+G groups and Shift ungroups with history',
      (tester) async {
        final harness = SelectToolTestHarness();
        final context = harness.context;
        final document = context.document;
        final ids = document.nodes.map((node) => node.id).toList();
        final bounds = document.nodes.map((node) => node.bounds()).toList();
        final before = document.toDataModel();
        context.selection.setSelection(ids);

        await _withKeys(tester, [modifier], () {
          expect(harness.keyDown(LogicalKeyboardKey.keyG), isTrue);
        });
        final group = document.groups.single;
        expect(context.selection.selectedNodeIds, [group.id]);
        expect(document.membersOf(group.id), ids);
        expect(document.nodes.map((node) => node.bounds()), bounds);
        final grouped = document.toDataModel();

        context.history.undo();
        expect(document.toDataModel().nodes, before.nodes);
        expect(document.groups, isEmpty);
        expect(context.history.canUndo, isFalse);
        context.history.redo();
        expect(document.toDataModel().groups, grouped.groups);
        expect(document.toDataModel().nodes, grouped.nodes);

        context.selection.setSelection([group.id]);
        await _withKeys(tester, [modifier, LogicalKeyboardKey.shiftLeft], () {
          expect(harness.keyDown(LogicalKeyboardKey.keyG), isTrue);
        });
        expect(document.groups, isEmpty);
        expect(document.nodes.map((node) => node.id), ids);
        expect(document.nodes.map((node) => node.bounds()), bounds);
        expect(context.selection.selectedNodeIds, ids);
        context.history.undo();
        expect(document.toDataModel().groups, grouped.groups);
        expect(document.toDataModel().nodes, grouped.nodes);
      },
    );
  }

  testWidgets('group shortcuts leave empty and single selections unchanged', (
    tester,
  ) async {
    final harness = SelectToolTestHarness();
    final context = harness.context;
    final before = context.document.toDataModel().nodes;
    expect(harness.keyDown(LogicalKeyboardKey.keyG), isFalse);
    context.selection.setSelection(
      context.document.nodes.map((node) => node.id),
    );
    expect(harness.keyDown(LogicalKeyboardKey.keyG), isFalse);
    await _withKeys(tester, [LogicalKeyboardKey.controlLeft], () {
      context.selection.clearSelection();
      expect(harness.keyDown(LogicalKeyboardKey.keyG), isFalse);
      context.selection.selectNode(context.document.nodes.first.id);
      expect(harness.keyDown(LogicalKeyboardKey.keyG), isTrue);
    });
    await _withKeys(tester, [
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.shiftLeft,
    ], () => expect(harness.keyDown(LogicalKeyboardKey.keyG), isTrue));
    expect(context.document.toDataModel().nodes, before);
    expect(context.history.canUndo, isFalse);
  });

  testWidgets('a new group sits where its top-most member was', (tester) async {
    final harness = SelectToolTestHarness();
    final document = harness.context.document;
    final [first, second] = document.nodes.toList();
    final third = document.addNode(
      second.copyWith(id: noId, origin: const Offset(400, 0)),
    );
    harness.context.selection.setSelection([third.id, first.id]);

    await _withKeys(tester, [LogicalKeyboardKey.controlLeft], () {
      expect(harness.keyDown(LogicalKeyboardKey.keyG), isTrue);
    });

    expect(document.nodes, [second, first, third]);
    expect(document.membersOf(document.groups.single.id), [first.id, third.id]);
    harness.context.history.undo();
    expect(document.nodes, [first, second, third]);
  });

  testWidgets('ungrouping multiple groups is one undo entry', (tester) async {
    final harness = SelectToolTestHarness();
    final document = harness.context.document;
    final groups = [
      for (final node in document.nodes)
        (node..groupId = document.addGroup(Group()).id).groupId!,
    ];
    harness.context.selection.setSelection(groups);

    await _withKeys(tester, [
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.shiftLeft,
    ], () => expect(harness.keyDown(LogicalKeyboardKey.keyG), isTrue));

    expect(document.groups, isEmpty);
    harness.context.history.undo();
    expect(document.groups, hasLength(2));
    expect(harness.context.history.canUndo, isFalse);
  });

  test('double-click enters a group; clicking the canvas leaves it', () {
    final harness = SelectToolTestHarness();
    final selection = harness.context.selection;
    final group = _groupAll(harness);
    final [first, second] = harness.context.document.nodes.toList();

    harness.doubleClick(const Offset(50, 50));
    expect(selection.enteredGroupId, group.id);
    expect(selection.selectedNodeIds, [first.id]);

    harness.click(const Offset(250, 50));
    expect(selection.enteredGroupId, group.id);
    expect(selection.selectedNodeIds, [second.id]);

    harness.click(const Offset(150, 300));
    expect(selection.enteredGroupId, isNull);
    expect(selection.selectedNodeIds, isEmpty);
  });

  testWidgets('Ctrl/Cmd click selects a node inside nested groups', (
    tester,
  ) async {
    final harness = SelectToolTestHarness();
    final document = harness.context.document;
    final selection = harness.context.selection;
    final outer = _groupAll(harness);
    final inner = document.addGroup(Group(groupId: outer.id));
    final second = document.nodes.last..groupId = inner.id;

    harness.click(const Offset(250, 50));
    expect(selection.selectedNodeIds, [outer.id]);

    await _withKeys(tester, [LogicalKeyboardKey.metaLeft], () {
      harness.click(const Offset(250, 50));
    });
    expect(selection.selectedNodeIds, [second.id]);
    expect(selection.enteredGroupId, inner.id);

    harness.context.escapeSelection();
    expect(selection.selectedNodeIds, [inner.id]);
    expect(selection.enteredGroupId, outer.id);
    harness.context.escapeSelection();
    expect(selection.selectedNodeIds, [outer.id]);
    expect(selection.enteredGroupId, isNull);
    harness.context.escapeSelection();
    expect(selection.selectedNodeIds, isEmpty);
  });

  test('select all and marquee stay within the entered group', () {
    final harness = SelectToolTestHarness();
    final document = harness.context.document;
    final selection = harness.context.selection;
    final group = _groupAll(harness);
    final members = document.membersOf(group.id);
    final outside = document.addNode(
      document.nodes.first.copyWith(id: noId, origin: const Offset(0, 200))
        ..groupId = null,
    );
    selection.enterGroup(group.id);

    harness.context.selectAll();
    expect(selection.selectedNodeIds, members);

    selection.clearSelection();
    harness.pointerDown(const Offset(-20, -20));
    harness.pointerMove(const Offset(320, 320));
    harness.pointerUp(const Offset(320, 320));
    expect(selection.selectedNodeIds, members);
    expect(selection.selectedNodeIds, isNot(contains(outside.id)));

    selection.enterGroup(null);
    harness.context.selectAll();
    expect(selection.selectedNodeIds, [group.id, outside.id]);
  });

  test('grouping every member of the entered group replaces it', () {
    final harness = SelectToolTestHarness();
    final document = harness.context.document;
    final outer = _groupAll(harness);
    harness.context.selection.enterGroup(outer.id);
    harness.context.selectAll();

    groupSelectedNodes(harness.context);

    final group = document.groups.single;
    expect(document.groupById(outer.id), isNull);
    expect(group.groupId, isNull);
    expect(harness.context.selection.enteredGroupId, isNull);
    expect(harness.context.selection.selectedNodeIds, [group.id]);
    harness.context.undo();
    expect(document.groups.map((group) => group.id), [outer.id]);
  });

  test('hovering outlines the unit a click would select', () {
    final harness = SelectToolTestHarness();
    final tool = harness.context.tool.activeTool as SelectTool;
    final group = _groupAll(harness);
    void hover(Offset world) => tool.onPointerHover(
      harness.context,
      world,
      harness.camera,
      isShiftPressed: false,
      isAltPressed: false,
    );

    hover(const Offset(50, 50));
    expect(tool.hoveredId, group.id);
    hover(const Offset(150, 300));
    expect(tool.hoveredId, isNull);

    // Leaving the canvas clears the outline.
    hover(const Offset(50, 50));
    harness.context.tool.onPointerExit(harness.context);
    expect(tool.hoveredId, isNull);
  });
}
