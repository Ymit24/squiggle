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
import 'package:squiggle_flutter/theme/document_colors.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

Feature _rect(Offset origin, {Color fill = const Color(0xFF2A4278)}) => Feature(
  origin: origin,
  size: const Size(160, 100),
  kind: FeatureKindRectangle(
    strokeColor: const Color(0xFF7AA2F7),
    fillColor: fill,
  ),
);

/// Names of the ringed swatches, stroke before fill.
List<String> _activeColors(WidgetTester tester) => [
  for (final swatch in tester.widgetList<StyleColorSwatch>(
    find.byType(StyleColorSwatch),
  ))
    if (swatch.isActive) swatch.tooltip,
];

void main() {
  setUpAll(() => Provider.debugCheckInvalidValueType = null);

  Future<EditorContext> mount(
    WidgetTester tester,
    List<Feature> features, {
    ThemeData? theme,
  }) async {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final editor = EditorContext(document: Document.fromFeatures(features));
    addTearDown(editor.dispose);
    editor.selection.setSelection([for (final f in features) f.id]);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? SquiggleThemeData.dark(),
        home: Provider<EditorContext>.value(
          value: editor,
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

  testWidgets('places text on both axes as one undo entry', (tester) async {
    final feature = _rect(Offset.zero);
    final editor = await mount(tester, [feature]);
    final kind = feature.kind as FeatureKindRectangle;
    await tester.tap(find.byType(TextPositionCell).first);
    expect(kind.labelVerticalAlignment, TextVerticalAlignment.top);
    expect(kind.labelHorizontalAlignment, TextHorizontalAlignment.left);
    editor.undo();
    expect(editor.history.canUndo, isFalse);
  });

  testWidgets('marks the active color in light mode and none when mixed', (
    tester,
  ) async {
    await mount(tester, [_rect(Offset.zero)], theme: SquiggleThemeData.light());
    expect(_activeColors(tester), ['Blue', 'Blue']);
    await tester.pumpWidget(const SizedBox.shrink());

    await mount(tester, [
      _rect(Offset.zero),
      _rect(const Offset(200, 0), fill: darkStylePresets[2].fillColor),
    ]);
    expect(_activeColors(tester), ['Blue']);
  });

  testWidgets('marks Black as the fill of a new shape', (tester) async {
    await mount(tester, [_rect(Offset.zero, fill: defaultFeatureFillColor)]);
    expect(_activeColors(tester), ['Blue', 'Black']);
  });

  testWidgets('every row spans the same width', (tester) async {
    await mount(tester, [
      for (final x in [0.0, 200.0, 400.0]) _rect(Offset(x, 0)),
    ]);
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
