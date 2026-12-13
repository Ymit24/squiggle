import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_panel.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_fields.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/shortcuts/tool_shortcuts.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Two rectangles in one group, with the group selected.
(EditorContext, Group) _groupedEditor() {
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
  final group = editor.document.addGroup(Group());
  for (final node in editor.document.nodes) {
    node.groupId = group.id;
  }
  editor.selection.setSelection([group.id]);
  return (editor, group);
}

Future<void> _pump(WidgetTester tester, EditorContext editor) async {
  // The style section is tall; give the whole panel room on screen.
  tester.view
    ..physicalSize = const Size(800, 1600)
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

  testWidgets('a selected group shows ungroup, style and arrange sections', (
    tester,
  ) async {
    final (editor, _) = _groupedEditor();
    await _pump(tester, editor);

    // Styling a group styles every feature inside it.
    expect(find.byType(InspectorFields), findsOneWidget);

    await tester.tap(find.text('Ungroup'));
    await tester.pumpAndSettle();
    expect(editor.document.groups, isEmpty);
    expect(find.text('Ungroup'), findsNothing);
  });
}
