import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_controls.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_panel.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_tab_button.dart';
import 'package:squiggle_flutter/editor/editor.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/drawing_inspector_fields.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/fill_opacity_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/style_color_swatch.dart';
import 'package:squiggle_flutter/editor/text_edit_model.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/tools/create_feature_tool.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

import '../support/test_database.dart';

final _bar = find.byType(ContextBarPanel);

Finder _tabButton(ContextBarTab tab) => find.byWidgetPredicate(
  (widget) => widget is ContextBarTabButton && widget.key == ValueKey(tab),
);

Finder _controlsOf(ContextBarTab tab) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is ContextBarControls && widget.tab == tab,
  ),
  matching: _controls,
);

final _controls = find.byWidgetPredicate(
  (widget) =>
      widget is StyleColorSwatch ||
      widget is InspectorOption ||
      widget is FillOpacitySelector,
);

/// Names of the ringed swatches, stroke before fill.
List<String> _activeColors(WidgetTester tester) => [
  for (final swatch in tester.widgetList<StyleColorSwatch>(
    find.byType(StyleColorSwatch),
  ))
    if (swatch.isActive) swatch.tooltip,
];

Rect _span(WidgetTester tester, Finder finder) => [
  for (final element in finder.evaluate())
    tester.getRect(find.byWidget(element.widget)),
].reduce((a, b) => a.expandToInclude(b));

Feature _rect(Offset origin, {Color fill = const Color(0xFF2A4278)}) => Feature(
  origin: origin,
  size: const Size(160, 100),
  kind: FeatureKindRectangle(
    strokeColor: const Color(0xFF7AA2F7),
    fillColor: fill,
  ),
);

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
    final database = createTestDatabase();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await database.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? SquiggleThemeData.dark(),
        home: MultiProvider(
          providers: [
            Provider<EditorContext>.value(value: editor),
            Provider<ImageRepository>(create: (_) => ImageRepository()),
            Provider<AppDatabase>.value(value: database),
          ],
          child: Scaffold(
            body: Editor(editorContext: editor, onBackToLibrary: () {}),
          ),
        ),
      ),
    );
    editor.selection.setSelection([for (final f in features) f.id]);
    await tester.pumpAndSettle();
    return editor;
  }

  Future<TestGesture> mouse(WidgetTester tester, Offset at) async {
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: at);
    addTearDown(gesture.removePointer);
    return gesture;
  }

  testWidgets('keeps its size and place while switching tabs', (tester) async {
    final selections = {
      'one shape': [_rect(const Offset(600, 400))],
      'three shapes': [
        for (final x in [400.0, 620.0, 840.0]) _rect(Offset(x, 400)),
      ],
      'a line': [
        Feature(
          origin: const Offset(600, 400),
          size: const Size(200, 100),
          kind: FeatureKindPolyline([Offset.zero, const Offset(200, 100)]),
        ),
      ],
      'text': [
        Feature(
          origin: const Offset(600, 400),
          size: const Size(200, 40),
          kind: FeatureKindText('Hello'),
        ),
      ],
      'an image': [
        Feature(
          origin: const Offset(600, 400),
          size: const Size(200, 100),
          kind: FeatureKindImage('missing'),
        ),
      ],
    };
    for (final MapEntry(key: name, value: features) in selections.entries) {
      await mount(tester, features);
      final size = tester.getRect(_bar);
      final tabs = tester
          .widgetList<ContextBarTabButton>(find.byType(ContextBarTabButton))
          .map((button) => (button.key! as ValueKey<ContextBarTab>).value)
          .toList();
      expect(tabs.length, greaterThan(1), reason: name);
      final places = {for (final t in tabs) t: tester.getRect(_tabButton(t))};
      for (final tab in tabs) {
        await tester.tap(_tabButton(tab));
        // Nothing may shift during the transition either.
        for (var frame = 0; frame < 8; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.getRect(_bar), size, reason: '$name, $tab');
        }
        for (final other in tabs) {
          expect(tester.getRect(_tabButton(other)), places[other]);
        }
        final controls = tester.getRect(
          find.byWidgetPredicate(
            (widget) => widget is ContextBarControls && widget.tab == tab,
          ),
        );
        final ends = _span(tester, _controlsOf(tab));
        expect(ends.left, controls.left, reason: '$name, $tab');
        expect(
          ends.right,
          closeTo(controls.right, 0.01),
          reason: '$name, $tab',
        );
        expect(
          controls.left - size.left,
          closeTo(size.right - controls.right, 0.01),
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('resting on a tab opens it, crossing it does not', (
    tester,
  ) async {
    await mount(tester, [_rect(const Offset(600, 400))]);
    bool isOpen(ContextBarTab tab) =>
        tester.widget<ContextBarTabButton>(_tabButton(tab)).isOpen;
    expect(isOpen(ContextBarTab.stroke), isTrue);

    final pointer = await mouse(tester, Offset.zero);
    await pointer.moveTo(tester.getCenter(_tabButton(ContextBarTab.fill)));
    await tester.pump(const Duration(milliseconds: 40));
    await pointer.moveTo(tester.getBottomRight(_bar) - const Offset(30, 20));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(isOpen(ContextBarTab.stroke), isTrue);

    await pointer.moveTo(tester.getCenter(_tabButton(ContextBarTab.fill)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(isOpen(ContextBarTab.fill), isTrue);
  });

  testWidgets('holds its place under the pointer while aligning', (
    tester,
  ) async {
    final editor = await mount(tester, [
      _rect(const Offset(400, 400)),
      _rect(const Offset(620, 520)),
    ]);
    bool isArrangeOpen() => tester
        .widget<ContextBarTabButton>(_tabButton(ContextBarTab.arrange))
        .isOpen;
    final pointer = await mouse(tester, Offset.zero);
    await pointer.moveTo(tester.getCenter(_tabButton(ContextBarTab.arrange)));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(isArrangeOpen(), isTrue);

    final place = tester.getRect(_bar);
    final alignTop = tester.getCenter(
      find
          .descendant(of: _bar, matching: find.byIcon(Icons.align_vertical_top))
          .hitTestable(),
    );
    await pointer.moveTo(alignTop);
    await pointer.down(alignTop);
    await pointer.up();
    await pointer.moveBy(const Offset(1, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(editor.history.canUndo, isTrue);
    expect(tester.getRect(_bar), place);
    expect(isArrangeOpen(), isTrue);

    // Panning still carries it along, without opening the tab that lands
    // under the pointer.
    editor.panByScreenDelta(const Offset(0, 40));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(tester.getRect(_bar), isNot(place));
    expect(isArrangeOpen(), isTrue);
    await pointer.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(_bar, findsOneWidget);
  });

  testWidgets('one click restyles the selection as one undo entry', (
    tester,
  ) async {
    final features = [
      _rect(const Offset(500, 400)),
      _rect(const Offset(760, 400)),
    ];
    final editor = await mount(tester, features);
    Set<Color> strokes() => {
      for (final f in features) (f.kind as FeatureKindRectangle).strokeColor,
    };
    expect(_activeColors(tester), ['Blue', 'Blue']);
    // The stroke palette comes first; its third swatch is red.
    await tester.tap(find.byType(StyleColorSwatch).at(2));
    await tester.pumpAndSettle();
    expect(strokes(), {const Color(0xFFF07178)});
    // The press belongs to the bar: the selection is untouched.
    expect(editor.selection.selectedNodeIds, hasLength(2));
    expect(_activeColors(tester), ['Red', 'Blue']);

    editor.undo();
    await tester.pumpAndSettle();
    expect(strokes(), {const Color(0xFF7AA2F7)});
    expect(editor.history.canUndo, isFalse);
  });

  testWidgets('steps aside during drags, marquees and text editing', (
    tester,
  ) async {
    final feature = _rect(const Offset(600, 400));
    final editor = await mount(tester, [feature]);
    expect(_bar, findsOneWidget);

    final before = tester.getTopLeft(_bar);
    final drag = await tester.startGesture(const Offset(680, 450));
    await drag.moveBy(const Offset(30, 40));
    await tester.pump();
    expect(_bar, findsNothing);
    await drag.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_bar), before + const Offset(30, 40));

    final marquee = await tester.startGesture(const Offset(400, 300));
    await marquee.moveTo(const Offset(1000, 800));
    await tester.pump();
    expect(editor.selection.isNotEmpty, isTrue);
    expect(_bar, findsNothing);
    await marquee.up();
    await tester.pumpAndSettle();
    expect(_bar, findsOneWidget);

    editor.startTextEdit(EditTextEditSession.forFeature(feature));
    await tester.pump();
    expect(_bar, findsNothing);
    editor.endTextEdit();
    await tester.pumpAndSettle();
    editor.selection.clearSelection();
    await tester.pump();
    expect(_bar, findsNothing);
  });

  testWidgets(
    'follows pan and zoom, and scrolling over it reaches the canvas',
    (tester) async {
      final editor = await mount(tester, [_rect(const Offset(600, 400))]);
      final before = tester.getTopLeft(_bar);
      editor.panByScreenDelta(const Offset(40, 25));
      await tester.pump();
      expect(tester.getTopLeft(_bar), before + const Offset(40, 25));

      final zoom = editor.camera.zoom;
      final pointer = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(tester.getCenter(_bar));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 60)));
      await tester.pump();
      expect(editor.camera.zoom, isNot(zoom));

      editor.panByScreenDelta(const Offset(5000, 0));
      await tester.pump();
      expect(_bar, findsNothing);
    },
  );

  testWidgets('hovering it does not outline the shape behind it', (
    tester,
  ) async {
    final behind = _rect(const Offset(600, 280));
    final selected = _rect(const Offset(600, 440));
    final editor = await mount(tester, [behind, selected]);
    editor.selection.setSelection([selected.id]);
    await tester.pumpAndSettle();
    final overlap = tester
        .getRect(_bar)
        .intersect(const Rect.fromLTWH(600, 280, 160, 100));
    expect(overlap.isEmpty, isFalse);
    final pointer = await mouse(tester, Offset.zero);
    await pointer.moveTo(overlap.center);
    await tester.pumpAndSettle();
    expect((editor.tool.activeTool as dynamic).hoveredId, isNull);
  });

  testWidgets('marks the active color in light mode and none when mixed', (
    tester,
  ) async {
    await mount(tester, [
      _rect(const Offset(600, 400)),
    ], theme: SquiggleThemeData.light());
    expect(_activeColors(tester), ['Blue', 'Blue']);
    await tester.pumpWidget(const SizedBox.shrink());

    await mount(tester, [
      _rect(const Offset(500, 400)),
      _rect(const Offset(760, 400), fill: darkStylePresets[2].fillColor),
    ]);
    expect(_activeColors(tester), ['Blue']);
  });

  testWidgets('edits selections while the panel only styles new shapes', (
    tester,
  ) async {
    final editor = await mount(tester, [_rect(const Offset(600, 400))]);
    final panel = find.byType(DrawingInspectorFields);
    expect((_bar.evaluate().length, panel.evaluate().length), (1, 0));

    editor.setTool(CreateFeatureTool.rect());
    await tester.pumpAndSettle();
    expect((_bar.evaluate().length, panel.evaluate().length), (0, 1));

    editor.setTool(SelectTool());
    await tester.pumpAndSettle();
    expect((_bar.evaluate().length, panel.evaluate().length), (0, 0));
  });

  testWidgets('styles every shape in a selected group', (tester) async {
    final features = [
      _rect(const Offset(500, 400)),
      _rect(const Offset(760, 400)),
    ];
    final editor = await mount(tester, features);
    final group = editor.document.addGroup(Group());
    for (final feature in features) {
      feature.groupId = group.id;
    }
    editor.selection.setSelection([group.id]);
    await tester.pumpAndSettle();
    // One unit has nothing to align with.
    expect(_tabButton(ContextBarTab.arrange), findsNothing);
    await tester.tap(find.byType(StyleColorSwatch).at(2));
    expect(
      [for (final f in features) (f.kind as FeatureKindRectangle).strokeColor],
      [const Color(0xFFF07178), const Color(0xFFF07178)],
    );
  });

  test('every field of every kind has a tab', () {
    final tabKeys = {for (final tab in ContextBarTab.values) ...tab.fieldKeys};
    for (final kind in <FeatureKind>[
      FeatureKindRectangle(),
      FeatureKindCircle(),
      FeatureKindText('Hello'),
      FeatureKindImage('missing'),
      FeatureKindPolyline([Offset.zero, const Offset(100, 0)]),
      FeatureKindPolyline([
        Offset.zero,
        const Offset(100, 0),
        const Offset(0, 100),
      ], isClosed: true),
    ]) {
      final keys = kind.buildInspectorFields().map((field) => field.fieldKey);
      expect(tabKeys, containsAll(keys), reason: '${kind.runtimeType}');
    }
  });
}
