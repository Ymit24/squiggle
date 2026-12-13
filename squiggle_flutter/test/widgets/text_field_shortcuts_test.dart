import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/shortcuts/tool_shortcuts.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

void main() {
  setUpAll(() => Provider.debugCheckInvalidValueType = null);

  testWidgets('typing in a text field never triggers canvas shortcuts', (
    tester,
  ) async {
    final editor = EditorContext(
      document: Document.fromFeatures([
        Feature(
          origin: Offset.zero,
          size: const Size(10, 10),
          kind: FeatureKindRectangle(),
        ),
      ]),
    );
    final selected = [editor.document.nodes.single.id];
    editor.selection.setSelection(selected);
    await tester.pumpWidget(
      MaterialApp(
        home: RepositoryProvider<EditorContext>.value(
          value: editor,
          child: const Material(child: ToolShortcuts(child: TextField())),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();

    for (final key in [
      LogicalKeyboardKey.keyR,
      LogicalKeyboardKey.backspace,
      LogicalKeyboardKey.escape,
    ]) {
      await tester.sendKeyEvent(key);
    }
    expect(editor.tool.activeTool, isA<SelectTool>());
    expect(editor.selection.selectedNodeIds, selected);
    expect(editor.document.nodes, hasLength(1));
  });
}
