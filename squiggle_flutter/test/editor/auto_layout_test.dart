import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/auto_layout_commands.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';

Feature _box(double x, double y) => Feature(
  origin: Offset(x, y),
  size: const Size(40, 20),
  kind: FeatureKindRectangle(),
);

/// Three boxes spread to the right, all selected.
EditorContext _editor() {
  final editor = EditorContext(
    document: Document.fromFeatures([
      _box(100, 100),
      _box(200, 130),
      _box(300, 110),
    ]),
  );
  editor.selection.setSelection(editor.document.nodes.map((node) => node.id));
  return editor;
}

List<Offset> _origins(Document document) => [
  for (final node in document.nodes) node.origin,
];

void main() {
  test('adding auto layout wraps the selection in one undo step', () {
    final editor = _editor();
    final before = _origins(editor.document);
    expect(canAddAutoLayout(editor), isTrue);

    addAutoLayout(editor);
    final group = editor.document.groups.single;
    expect(group.layout?.direction, StackDirection.row);
    expect(editor.selection.selectedNodeIds, [group.id]);
    expect(_origins(editor.document), const [
      Offset(100, 100),
      Offset(156, 100),
      Offset(212, 100),
    ]);
    expect(canAddAutoLayout(editor), isFalse);

    editor.undo();
    expect(editor.document.groups, isEmpty);
    expect(_origins(editor.document), before);
  });

  test('an existing group takes its direction from its members', () {
    final editor = _editor();
    groupSelectedNodes(editor);
    addAutoLayout(editor);
    expect(editor.document.groups.single.layout?.direction, StackDirection.row);
  });

  test('dragging a member reorders it while the stack stays put', () {
    final editor = _editor();
    addAutoLayout(editor);
    final [first, second, third] = editor.document.nodes.toList();

    editor.history.run('Drag', (transaction) {
      transaction.update(first, (node) => node.origin += const Offset(150, 40));
    });
    expect(second.origin, const Offset(100, 100));
    expect(third.origin, const Offset(156, 100));
    expect(first.origin, const Offset(212, 100));
  });

  test('moving every member moves the stack', () {
    final editor = _editor();
    addAutoLayout(editor);
    final nodes = editor.document.nodes.toList();
    final before = _origins(editor.document);

    editor.history.run('Drag', (transaction) {
      transaction.watch(nodes);
      for (final node in nodes) {
        node.origin += const Offset(-50, 25);
      }
    });
    expect(_origins(editor.document), [
      for (final origin in before) origin + const Offset(-50, 25),
    ]);
  });

  test('changing the layout re-solves it and undo restores positions', () {
    final editor = _editor();
    addAutoLayout(editor);
    final group = editor.document.groups.single;
    final before = _origins(editor.document);

    setStackLayout(
      editor,
      group,
      const StackLayout(direction: StackDirection.grid, gap: 0),
    );
    expect(_origins(editor.document), const [
      Offset(100, 100),
      Offset(140, 100),
      Offset(100, 120),
    ]);
    editor.undo();
    expect(group.layout?.direction, StackDirection.row);
    expect(_origins(editor.document), before);

    // Removing auto layout leaves members where they are.
    setStackLayout(editor, group, null);
    expect(group.layout, isNull);
    expect(_origins(editor.document), before);
  });

  test('nested stacks are solved innermost first', () {
    final editor = EditorContext(document: Document());
    final document = editor.document;
    editor.history.run('Build', (transaction) {
      final outer = transaction.addGroup(Group(layout: const StackLayout()));
      final inner = transaction.addGroup(
        Group(
          groupId: outer.id,
          layout: const StackLayout(direction: StackDirection.row, gap: 0),
        ),
      );
      transaction
        ..add(_box(0, 0)..groupId = inner.id)
        ..add(_box(300, 0)..groupId = inner.id)
        ..add(_box(0, 200)..groupId = outer.id);
    });
    expect(_origins(document), const [
      Offset(0, 0),
      Offset(40, 0),
      Offset(0, 36),
    ]);
    expect(Node.boundsOf(document.nodes), const Rect.fromLTWH(0, 0, 80, 56));
  });

  test('auto layout survives saving and loading', () {
    final editor = _editor();
    addAutoLayout(editor);
    final loaded = Document.fromDataModel(editor.document.toDataModel());
    expect(loaded.groups.single.layout, editor.document.groups.single.layout);
  });
}
