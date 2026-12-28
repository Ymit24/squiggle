import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/widgets/document_viewport.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/create_feature_tool.dart';
import 'package:squiggle_flutter/tools/create_line_tool.dart';
import 'package:squiggle_flutter/tools/pan_tool.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';
import 'package:squiggle_flutter/tools/tool.dart';

import '../../support/test_database.dart';

void main() {
  testWidgets(
    'the canvas repaints for its own changes, not for a button over it',
    (tester) async {
      final tool = _CountingPanTool();
      final context = await _pumpViewport(
        tester,
        tool,
        overlay: FilledButton(onPressed: () {}, child: const Text('Library')),
      );

      final button = tester.getCenter(find.byType(FilledButton));
      final mouse = await _hoverAt(tester, button);
      await mouse.down(button);
      await tester.pumpAndSettle();
      await mouse.up();
      await tester.pumpAndSettle();
      expect(tool.paints, 0);

      context.panByScreenDelta(const Offset(10, 0));
      await tester.pump();
      expect(tool.paints, 1);
    },
  );

  testWidgets('hovering repaints the canvas only when the outline changes', (
    tester,
  ) async {
    final tool = _CountingSelectTool();
    final rectangle = Feature(
      origin: const Offset(100, 100),
      size: const Size(100, 100),
      kind: FeatureKindRectangle(),
    );
    await _pumpViewport(
      tester,
      tool,
      document: Document.fromFeatures([rectangle]),
    );

    final mouse = await _hoverAt(tester, const Offset(400, 300));
    await _hover(tester, mouse, const Offset(410, 310));
    await _hover(tester, mouse, const Offset(420, 320));
    expect(tool.paints, 0);

    await _hover(tester, mouse, const Offset(150, 150));
    expect(tool.hoveredId, rectangle.id);
    expect(tool.paints, 1);

    await _hover(tester, mouse, const Offset(160, 160));
    expect(tool.paints, 1);

    await _hover(tester, mouse, const Offset(400, 300));
    expect(tool.hoveredId, isNull);
    expect(tool.paints, 2);
  });

  testWidgets('the line being placed follows the hovering pointer', (
    tester,
  ) async {
    final tool = _CountingLineTool();
    await _pumpViewport(tester, tool);

    final mouse = await _hoverAt(tester, const Offset(100, 100));
    await mouse.down(const Offset(100, 100));
    await mouse.up();
    await tester.pumpAndSettle();
    tool.paints = 0;

    await _hover(tester, mouse, const Offset(200, 150));
    expect(tool.paints, 1);
  });

  testWidgets('a cancelled drag clears its preview from the canvas', (
    tester,
  ) async {
    final tool = _CountingFeatureTool(kind: FeatureKindRectangle());
    await _pumpViewport(tester, tool);

    final mouse = await _hoverAt(tester, const Offset(100, 100));
    await mouse.down(const Offset(100, 100));
    await mouse.moveTo(const Offset(200, 200));
    await tester.pumpAndSettle();
    tool.paints = 0;

    await mouse.cancel();
    await tester.pumpAndSettle();
    expect(tool.paints, 1);
  });
}

/// Pumps a viewport using [tool], whose paints are counted from here on.
Future<EditorContext> _pumpViewport(
  WidgetTester tester,
  _PaintCounting tool, {
  Document? document,
  Widget? overlay,
}) async {
  final database = createTestDatabase();
  addTearDown(database.close);
  final context = EditorContext(document: document ?? Document())
    ..setTool(tool);
  addTearDown(context.dispose);
  await tester.pumpWidget(
    RepositoryProvider.value(
      value: database,
      child: MaterialApp(
        home: Stack(
          children: [
            DocumentViewport(
              editorContext: context,
              imageRepository: ImageRepository(images: database.imagesDao),
            ),
            ?overlay,
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  tool.paints = 0;
  return context;
}

Future<TestGesture> _hoverAt(WidgetTester tester, Offset position) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: position);
  await tester.pumpAndSettle();
  return mouse;
}

Future<void> _hover(
  WidgetTester tester,
  TestGesture mouse,
  Offset position,
) async {
  await mouse.moveTo(position);
  await tester.pumpAndSettle();
}

mixin _PaintCounting on Tool {
  int paints = 0;

  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository,
    Brightness brightness,
  ) {
    paints++;
    super.paint(canvas, camera, context, imageRepository, brightness);
  }
}

class _CountingPanTool = PanTool with _PaintCounting;
class _CountingSelectTool = SelectTool with _PaintCounting;
class _CountingLineTool = CreateLineTool with _PaintCounting;
class _CountingFeatureTool = CreateFeatureTool with _PaintCounting;
