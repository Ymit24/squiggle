import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/shortcuts/tool_shortcuts.dart';
import 'package:squiggle_flutter/editor/widgets/context_menu.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

EditorContext selectedContext() {
  final context = EditorContext(
    document: Document.fromFeatures([
      Feature(
        origin: const Offset(10, 20),
        size: const Size(40, 60),
        kind: FeatureKindRectangle(),
      ),
      Feature(
        origin: const Offset(100, 200),
        size: const Size(50, 70),
        kind: FeatureKindCircle(),
      ),
    ]),
  );
  context.selection.setSelection(context.document.nodes.map((node) => node.id));
  return context;
}

Future<void> pressDuplicate(
  WidgetTester tester,
  LogicalKeyboardKey modifier,
) async {
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
  await tester.sendKeyUpEvent(modifier);
  await tester.pump();
}

void expectDuplicationAndReplay(EditorContext context) {
  final nodes = context.document.nodes;
  final copies = context.selection.selectedNodeIds;
  expect(nodes, hasLength(4));
  expect(copies, hasLength(2));
  // Each copy sits just above its original.
  for (final id in copies) {
    final index = nodes.indexWhere((node) => node.id == id);
    expect(nodes[index].origin, nodes[index - 1].origin + const Offset(64, 64));
  }
  final after = context.document.toDataModel().toJson();
  context.undo();
  expect(context.document.nodes, hasLength(2));
  expect(context.history.canUndo, isFalse);
  context.redo();
  expect(context.document.toDataModel().toJson(), after);
}

Future<void> pumpShortcuts(
  WidgetTester tester,
  EditorContext context, {
  bool textEditOpen = false,
  Widget child = const SizedBox.expand(),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RepositoryProvider<EditorContext>.value(
        value: context,
        child: Material(
          child: ToolShortcuts(textEditOpen: textEditOpen, child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => Provider.debugCheckInvalidValueType = null);

  const modifier = LogicalKeyboardKey.meta;

  testWidgets('$modifier + D duplicates and supports undo/redo', (
    tester,
  ) async {
    final context = selectedContext();
    await pumpShortcuts(tester, context);
    await pressDuplicate(tester, modifier);
    expectDuplicationAndReplay(context);
  });

  testWidgets('$modifier + D leaves text editing active', (tester) async {
    final context = selectedContext();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await pumpShortcuts(
      tester,
      context,
      textEditOpen: true,
      child: TextField(focusNode: focus),
    );
    focus.requestFocus();
    await tester.pump();
    await pressDuplicate(tester, modifier);
    expect(focus.hasFocus, isTrue);
    expect(context.document.nodes, hasLength(2));
    expect(context.history.canUndo, isFalse);
  });

  testWidgets('context menu Duplicate selects copies and supports undo/redo', (
    tester,
  ) async {
    final context = selectedContext();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) => Scaffold(
            body: TextButton(
              onPressed: () => showCanvasContextMenu(
                buildContext,
                editorContext: context,
                localScreenPosition: const Offset(30, 30),
                imageRepository: ImageRepository(),
              ),
              child: const Text('Open menu'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(find.byType(ContextMenu), findsNothing);
    expectDuplicationAndReplay(context);
  });
}
