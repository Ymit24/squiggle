import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_panel.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/shortcuts/tool_shortcuts.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Two rectangles side by side, both selected.
EditorContext _editor() {
  final editor = EditorContext(
    document: Document.fromFeatures([
      for (final x in [0.0, 200.0])
        Feature(
          origin: Offset(x, 0),
          size: const Size(100, 100),
          kind: FeatureKindRectangle(),
        ),
    ]),
  );
  editor.selection.setSelection(editor.document.nodes.map((node) => node.id));
  return editor;
}

Future<void> _pump(WidgetTester tester, EditorContext editor) async {
  tester.view
    ..physicalSize = const Size(800, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: SquiggleThemeData.dark(),
      home: RepositoryProvider<EditorContext>.value(
        value: editor,
        child: Material(
          child: ToolShortcuts(
            child: Align(
              alignment: Alignment.topLeft,
              child: InspectorPanel(editorContext: editor),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => Provider.debugCheckInvalidValueType = null);

  testWidgets('Shift+A wraps the selection in a row', (tester) async {
    final editor = _editor();
    await _pump(tester, editor);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();

    final group = editor.document.groups.single;
    expect(group.layout?.direction, StackDirection.row);
    expect(editor.document.nodes.last.origin, const Offset(116, 0));
    expect(find.byTooltip('Remove auto layout'), findsOneWidget);
  });

  testWidgets('a group gains auto layout from the inspector', (tester) async {
    final editor = _editor();
    await _pump(tester, editor);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final group = editor.document.groups.single;
    final [first, second] = editor.document.nodes.toList();

    await tester.tap(find.byTooltip('Add auto layout'));
    await tester.pumpAndSettle();
    expect(group.layout?.direction, StackDirection.row);
    expect(second.origin, const Offset(116, 0));

    await tester.tap(find.byTooltip('Column'));
    await tester.pumpAndSettle();
    expect(second.origin, const Offset(0, 116));

    await tester.tap(find.byTooltip('Increase gap'));
    await tester.pumpAndSettle();
    expect(group.layout?.gap, 20);
    expect(second.origin, const Offset(0, 120));

    await tester.tap(find.byTooltip('Grid'));
    await tester.pumpAndSettle();
    expect(find.text('Columns'), findsOneWidget);
    await tester.tap(find.byTooltip('Decrease columns'));
    await tester.pumpAndSettle();
    expect(group.layout?.columns, 1);
    expect(second.origin, const Offset(0, 120));

    await tester.tap(find.byTooltip('Remove auto layout'));
    await tester.pumpAndSettle();
    expect(group.layout, isNull);
    expect(find.byTooltip('Add auto layout'), findsOneWidget);
    expect(first.origin, Offset.zero);
  });
}
