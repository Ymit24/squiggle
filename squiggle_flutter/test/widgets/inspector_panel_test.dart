import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_panel.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/color_row.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/fill_opacity_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/style_color_swatch.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_position_cell.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_position_selector.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/tools/create_feature_tool.dart';

/// Names of the ringed swatches, stroke before fill.
List<String> _activeColors(WidgetTester tester) => [
  for (final swatch in tester.widgetList<StyleColorSwatch>(
    find.byType(StyleColorSwatch),
  ))
    if (swatch.isActive) swatch.tooltip,
];

void main() {
  setUpAll(() => Provider.debugCheckInvalidValueType = null);

  /// The panel while a new rectangle is about to be drawn.
  Future<EditorContext> mount(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final editor = EditorContext(document: Document())
      ..setTool(CreateFeatureTool.rect());
    addTearDown(editor.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: SquiggleThemeData.dark(),
        home: MultiProvider(
          providers: [
            Provider<EditorContext>.value(value: editor),
            Provider<ImageRepository>(create: (_) => ImageRepository()),
          ],
          child: Material(
            child: Align(
              alignment: Alignment.topLeft,
              child: InspectorPanel(editorContext: editor),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return editor;
  }

  testWidgets('places text on both axes in one click', (tester) async {
    final editor = await mount(tester);
    await tester.tap(find.byType(TextPositionCell).first);
    await tester.pumpAndSettle();
    expect(editor.brushes.active.values, {
      'verticalAlignment': TextVerticalAlignment.top.name,
      'horizontalAlignment': TextHorizontalAlignment.left.name,
    });
  });

  testWidgets('marks Black as the fill of a new shape', (tester) async {
    await mount(tester);
    expect(_activeColors(tester), ['White', 'Black']);
  });

  testWidgets('every row spans the same width', (tester) async {
    await mount(tester);
    final controls = find.byWidgetPredicate(
      (widget) =>
          widget is StyleColorSwatch ||
          widget is InspectorOption ||
          widget is ColorRow ||
          widget is FillOpacitySelector,
    );
    final byRow = <double, Rect>{};
    for (final element in controls.evaluate()) {
      final rect = tester.getRect(find.byWidget(element.widget));
      byRow.update(
        rect.top,
        (row) => row.expandToInclude(rect),
        ifAbsent: () => rect,
      );
    }
    expect(byRow.length, greaterThan(7));
    final panel = tester.getRect(find.byType(InspectorPanel));
    // Text size shares its row with the position grid.
    final position = tester.getRect(find.byType(TextPositionSelector));
    for (final row in byRow.values) {
      final right = row.top == position.top ? position.right : row.right;
      expect(row.left, closeTo(panel.left + 12, 0.01));
      expect(right, closeTo(panel.right - 12, 0.01));
    }
  });
}
