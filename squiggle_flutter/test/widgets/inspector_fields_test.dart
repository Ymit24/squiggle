import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_panel.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/fill_opacity_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/fill_type_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/stroke_type_selector.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';

void main() {
  /// Opens [tab] of the context bar with every node of [editor] selected.
  Future<void> pumpBar(
    WidgetTester tester,
    EditorContext editor,
    ContextBarTab tab,
  ) async {
    editor.selection.setSelection([
      for (final node in editor.document.nodes) node.id,
    ]);
    final open = ValueNotifier(tab);
    addTearDown(open.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ContextBarPanel(editorContext: editor, tab: open),
          ),
        ),
      ),
    );
  }

  Finder swatches() => find.descendant(
    of: find.byType(StrokeTypeSelector),
    matching: find.byType(InspectorOption),
  );

  testWidgets(
    'the context bar updates mixed shapes without changing drawing defaults',
    (tester) async {
      final kinds = <FeatureKind>[
        FeatureKindRectangle(),
        FeatureKindCircle(strokeType: StrokeType.dotted),
        FeatureKindPolyline([
          Offset.zero,
          const Offset(100, 0),
        ], strokeType: StrokeType.dashed),
      ];
      final features = [
        for (final kind in kinds)
          Feature(origin: Offset.zero, size: const Size(100, 60), kind: kind),
      ];
      final context = EditorContext(document: Document.fromFeatures(features));
      List<StrokeType> types() => [
        for (final feature in features)
          (feature.kind as StrokeTypeCapable).strokeType,
      ];
      await pumpBar(tester, context, ContextBarTab.line);
      expect(swatches(), findsNWidgets(3));
      expect(
        tester
            .widgetList<InspectorOption>(swatches())
            .every((swatch) => !swatch.isActive),
        isTrue,
      );
      await tester.tap(swatches().at(StrokeType.dotted.index));
      expect(types(), [
        StrokeType.dotted,
        StrokeType.dotted,
        StrokeType.dotted,
      ]);
      await tester.pump();
      expect(tester.widget<InspectorOption>(swatches().at(2)).isActive, isTrue);

      context.undo();
      expect(types(), [StrokeType.solid, StrokeType.dotted, StrokeType.dashed]);
      context.redo();
      expect(types(), [
        StrokeType.dotted,
        StrokeType.dotted,
        StrokeType.dotted,
      ]);

      for (final kind in <FeatureKind>[
        FeatureKindRectangle(),
        FeatureKindCircle(),
        FeatureKindPolyline([Offset.zero, const Offset(100, 0)]),
      ]) {
        context.brushes.active.applyTo(kind);
        expect((kind as StrokeTypeCapable).strokeType, StrokeType.solid);
      }
    },
  );

  testWidgets(
    'selection fill choices support undo without changing new shape styles',
    (tester) async {
      final features = [
        for (final kind in <FeatureKind>[
          FeatureKindRectangle(),
          FeatureKindCircle(fillType: FillType.lines),
          FeatureKindPolyline([Offset.zero, const Offset(100, 0)]),
        ])
          Feature(origin: Offset.zero, size: const Size(100, 60), kind: kind),
      ];
      final context = EditorContext(document: Document.fromFeatures(features));
      List<FillType> types() => [
        for (final feature in features.take(2))
          (feature.kind as FillTypeCapable).fillType,
      ];
      await pumpBar(tester, context, ContextBarTab.fill);
      final swatches = find.descendant(
        of: find.byType(FillTypeSelector),
        matching: find.byType(InspectorOption),
      );
      expect(swatches, findsNWidgets(3));
      expect(
        tester
            .widgetList<InspectorOption>(swatches)
            .every((swatch) => !swatch.isActive),
        isTrue,
      );
      for (final type in FillType.values) {
        await tester.tap(swatches.at(type.index));
        expect(types(), [type, type]);
      }
      context.undo();
      expect(types(), [FillType.lines, FillType.lines]);
      context.redo();
      expect(types(), [FillType.crosshatch, FillType.crosshatch]);

      for (final kind in <FeatureKind>[
        FeatureKindRectangle(),
        FeatureKindCircle(),
      ]) {
        context.brushes.active.applyTo(kind);
        expect((kind as FillTypeCapable).fillType, FillType.solid);
      }
      final line = features.last;
      expect(
        line.kind
            .buildInspectorFields(feature: line)
            .any((field) => field.fieldKey == 'fillType'),
        isFalse,
        reason: 'open lines hide fill',
      );
    },
  );

  testWidgets('fill opacity slider affects fills but not stroke colors', (
    tester,
  ) async {
    final features = [
      for (final kind in <FeatureKind>[
        FeatureKindRectangle(),
        FeatureKindCircle(),
      ])
        Feature(origin: Offset.zero, size: const Size(100, 60), kind: kind),
    ];
    final context = EditorContext(document: Document.fromFeatures(features));
    Iterable<FillColorCapable> kinds() =>
        features.map((feature) => feature.kind as FillColorCapable);
    final strokeColors = features
        .map((feature) => (feature.kind as StrokeColorCapable).strokeColor)
        .toList();

    await pumpBar(tester, context, ContextBarTab.fill);

    expect(find.byType(FillOpacitySelector), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    await tester.drag(find.byType(Slider), const Offset(-200, 0));
    await tester.pump();

    final opacity = kinds().map((kind) => kind.fillOpacity).toList();
    expect(opacity.first, lessThan(1));
    expect(opacity, [opacity.first, opacity.first]);
    expect(
      features.map(
        (feature) => (feature.kind as StrokeColorCapable).strokeColor,
      ),
      strokeColors,
    );
  });
}
