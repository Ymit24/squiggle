import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/widgets/empty_canvas_welcome.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/tools/create_feature_tool.dart';

Feature _rect() => Feature(
  origin: Offset.zero,
  size: const Size(20, 20),
  kind: FeatureKindRectangle(),
);

Future<EditorContext> _pump(WidgetTester tester, Document document) async {
  final editor = EditorContext(document: document);
  addTearDown(editor.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: SquiggleThemeData.dark(),
      home: Scaffold(body: EmptyCanvasWelcome(editorContext: editor)),
    ),
  );
  return editor;
}

double _opacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

void main() {
  testWidgets('greets an empty canvas', (tester) async {
    await _pump(tester, Document());

    expect(find.text('Welcome to Squiggle'), findsOneWidget);
    expect(_opacity(tester), 1);
  });

  testWidgets('is absent when the document already has content', (
    tester,
  ) async {
    await _pump(tester, Document.fromFeatures([_rect()]));

    expect(find.text('Welcome to Squiggle'), findsNothing);
  });

  testWidgets('fades while a creation tool is active', (tester) async {
    final editor = await _pump(tester, Document());

    editor.setTool(CreateFeatureTool.rect());
    await tester.pump();

    expect(_opacity(tester), 0);
  });

  testWidgets('stays dismissed after the first content is removed', (
    tester,
  ) async {
    final editor = await _pump(tester, Document());

    final node = editor.document.addNode(_rect());
    editor.notifyViewportChanged();
    await tester.pump();
    expect(find.text('Welcome to Squiggle'), findsNothing);

    editor.document.removeNode(node.id);
    editor.notifyViewportChanged();
    await tester.pump();
    expect(find.text('Welcome to Squiggle'), findsNothing);
  });
}
