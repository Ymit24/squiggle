import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/text_edit/widgets/text_edit_overlay.dart';
import 'package:squiggle_flutter/editor/text_edit_model.dart';
import 'package:squiggle_flutter/editor/widgets/context_menu.dart';
import 'package:squiggle_flutter/editor/widgets/editor_interactions.dart';
import 'package:squiggle_flutter/editor/widgets/pointer_claims.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/tools/create_line_tool.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

Future<EditorContext> _pumpEditor(
  WidgetTester tester, {
  Document? document,
  PointerClaims? claims,
  Widget? overlay,
  Widget? underlay,
  Feature? editing,
}) async {
  final editor = EditorContext(document: document ?? Document());
  final session = editing == null
      ? null
      : EditTextEditSession.forFeature(editing);
  if (session != null) editor.startTextEdit(session);
  final canvasKey = GlobalKey();
  final pointerClaims = claims ?? PointerClaims();
  final images = ImageRepository();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    images.dispose();
    editor.dispose();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: SquiggleThemeData.dark(),
      home: EditorInteractions(
        context: editor,
        canvasKey: canvasKey,
        imageRepository: images,
        pointerClaims: pointerClaims,
        child: Stack(
          children: [
            SizedBox.expand(key: canvasKey),
            ?underlay,
            ?overlay,
            if (session != null)
              TextEditOverlay(
                session: session,
                pointerClaims: pointerClaims,
                editorContext: editor,
              ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return editor;
}

Future<void> _rightClick(WidgetTester tester, Offset position) async {
  final gesture = await tester.startGesture(
    position,
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );
  await gesture.up();
  await tester.pumpAndSettle();
}

Feature _rectangle(Offset origin) => Feature(
  origin: origin,
  size: const Size(100, 100),
  kind: FeatureKindRectangle(),
);

void main() {
  testWidgets('Select All selects the document and dismisses the menu', (
    tester,
  ) async {
    final first = _rectangle(const Offset(100, 100));
    final second = _rectangle(const Offset(300, 300));
    final editor = await _pumpEditor(
      tester,
      document: Document.fromFeatures([first, second]),
    );
    await _rightClick(tester, const Offset(600, 400));
    await tester.tap(find.text('Select All'));
    await tester.pumpAndSettle();

    expect(editor.selection.selectedNodeIds, [first.id, second.id]);
    expect(find.byType(ContextMenu), findsNothing);
    expect(editor.history.canUndo, isFalse);
  });

  for (final (description, clicks, expected) in [
    (
      'ends a line on one point',
      const [Offset(100, 100), Offset(200, 100), Offset(300, 200)],
      const [Offset.zero, Offset(100, 0), Offset(200, 100)],
    ),
    ('on the first point draws nothing', const [Offset(100, 100)], null),
  ]) {
    testWidgets('double-clicking $description', (tester) async {
      final editor = await _pumpEditor(tester);
      editor.setTool(CreateLineTool());
      var time = Duration.zero;
      Future<void> click(Offset position) async {
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.down(position, timeStamp: time);
        await mouse.up(timeStamp: time);
      }

      for (final position in clicks) {
        time += const Duration(seconds: 1);
        await click(position);
      }
      time += kDoubleClickInterval ~/ 2;
      await click(clicks.last);

      final lines = editor.document.nodes.cast<Feature>();
      expect(
        lines.map((line) => (line.kind as FeatureKindPolyline).localPoints),
        [?expected],
      );
      expect(editor.tool.activeTool, isA<SelectTool>());
    });
  }

  testWidgets('a right drag keeps panning back to its start without a menu', (
    tester,
  ) async {
    final editor = await _pumpEditor(tester);
    final right = await tester.startGesture(
      const Offset(300, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await right.moveBy(const Offset(60, 0));
    expect(editor.camera.location, const Offset(-60, 0));
    await right.moveBy(const Offset(-57, 0));
    expect(editor.camera.location, const Offset(-3, 0));
    await right.moveBy(const Offset(-3, 0));
    await right.up();
    await tester.pumpAndSettle();
    expect(editor.camera.location, Offset.zero);
    expect(find.byType(ContextMenu), findsNothing);

    await _rightClick(tester, const Offset(300, 300));
    expect(find.byType(ContextMenu), findsOneWidget);
  });

  group('viewport motion', () {
    const center = Offset(400, 300);

    /// Releases a trackpad pan while it is still moving right.
    Future<void> fling(WidgetTester tester) async {
      await tester.trackpadFling(
        find.byType(EditorInteractions),
        const Offset(100, 0),
        1000,
      );
      await tester.pump();
    }

    testWidgets('a trackpad pan keeps moving after release until a press', (
      tester,
    ) async {
      final editor = await _pumpEditor(tester);
      await fling(tester);
      final released = editor.camera.location.dx;
      expect(released, closeTo(-100, 0.01));

      await tester.pump(const Duration(milliseconds: 100));
      expect(editor.camera.location.dx, lessThan(released));

      final press = await tester.startGesture(center);
      final pressed = editor.camera.location;
      await tester.pump(const Duration(milliseconds: 100));
      expect(editor.camera.location, pressed);
      await press.up();
    });

    testWidgets('leaving the canvas ends the motion', (tester) async {
      final editor = await _pumpEditor(tester);
      await fling(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final left = editor.camera.location;
      await tester.pump(const Duration(milliseconds: 100));
      expect(editor.camera.location, left);
    });

    testWidgets('a pinch zooms about the pointer and does not fling', (
      tester,
    ) async {
      final editor = await _pumpEditor(tester);
      final pinch = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      await pinch.panZoomStart(center);
      await pinch.panZoomUpdate(center, scale: 2);
      expect(editor.camera.zoom, closeTo(0.2973, 0.0001));
      expect(
        editor.camera.screenToWorld(center),
        offsetMoreOrLessEquals(center, epsilon: 0.001),
      );

      final zoomed = editor.camera.copy();
      await pinch.panZoomEnd();
      await tester.pump(const Duration(milliseconds: 100));
      expect(editor.camera, zoomed);
    });

    testWidgets('the wheel zooms about the pointer and repaints', (
      tester,
    ) async {
      final editor = await _pumpEditor(tester);
      var changes = 0;
      editor.addListener(() => changes++);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(center));
      changes = 0;

      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 100)));
      expect(editor.camera.zoom, closeTo(1.2214, 0.0001));
      expect(
        editor.camera.screenToWorld(center),
        offsetMoreOrLessEquals(center, epsilon: 0.001),
      );
      expect(changes, 1);
    });
  });

  testWidgets('a cancelled right press neither pans nor opens the menu', (
    tester,
  ) async {
    final editor = await _pumpEditor(tester);
    final right = await tester.startGesture(
      const Offset(300, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await right.cancel();

    final middle = await tester.startGesture(
      const Offset(300, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await middle.moveBy(const Offset(60, 0));
    await middle.up();
    await tester.pumpAndSettle();
    expect(editor.camera.location, Offset.zero);
    expect(find.byType(ContextMenu), findsNothing);
  });

  testWidgets('a cancelled left drag stops moving the node under it', (
    tester,
  ) async {
    final node = _rectangle(const Offset(100, 100));
    final editor = await _pumpEditor(
      tester,
      document: Document.fromFeatures([node]),
    );
    final left = await tester.startGesture(const Offset(150, 150));
    await left.moveBy(const Offset(40, 0));
    expect(node.origin, const Offset(140, 100));
    await left.cancel();
    expect(editor.document.nodes.single.origin, const Offset(100, 100));
    expect(editor.history.canUndo, isFalse);
  });

  for (final (name, button) in [
    ('right', kSecondaryButton),
    ('middle', kMiddleMouseButton),
  ]) {
    testWidgets('a $name click between two clicks breaks the double-click', (
      tester,
    ) async {
      const position = Offset(300, 300);
      final editor = await _pumpEditor(tester);
      Future<void> click([int buttons = kPrimaryButton]) async {
        final gesture = await tester.startGesture(
          position,
          kind: PointerDeviceKind.mouse,
          buttons: buttons,
        );
        await gesture.up();
      }

      await click();
      await click(button);
      if (button == kSecondaryButton) {
        // Dismiss the menu so the next click reaches the canvas.
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.byType(ContextMenu))).pop();
        await tester.pumpAndSettle();
      }
      await click();
      expect(editor.textEdit.session, isNull);

      await click();
      expect(editor.textEdit.session, isA<CreateTextEditSession>());
    });
  }

  testWidgets('right-click selects the topmost node at the world position', (
    tester,
  ) async {
    final original = _rectangle(Offset.zero);
    final underneath = _rectangle(const Offset(680, 680));
    final target = _rectangle(const Offset(690, 690));
    final editor = await _pumpEditor(
      tester,
      document: Document.fromFeatures([original, underneath, target]),
    );
    editor.selection.selectNode(original.id);
    editor.camera.location = const Offset(100, 100);
    editor.camera.zoom = 2;

    await _rightClick(tester, const Offset(300, 300));
    expect(editor.selection.selectedNodeIds, [target.id]);
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(editor.document.nodeById(target.id), isNull);
    expect(editor.document.nodeById(original.id), same(original));
    expect(editor.document.nodeById(underneath.id), same(underneath));
    expect(editor.selection.isEmpty, isTrue);
    expect(find.byType(ContextMenu), findsNothing);
    editor.undo();
    expect(editor.document.nodeById(target.id), isNotNull);
    editor.redo();
    expect(editor.document.nodeById(target.id), isNull);
    expect(editor.document.nodeById(original.id), same(original));
    expect(editor.document.nodeById(underneath.id), same(underneath));
  });

  testWidgets('right-click preserves selection on selected nodes and canvas', (
    tester,
  ) async {
    final first = _rectangle(const Offset(100, 100));
    final second = _rectangle(const Offset(300, 300));
    final editor = await _pumpEditor(
      tester,
      document: Document.fromFeatures([first, second]),
    );
    editor.selection.setSelection([first.id, second.id]);

    await _rightClick(tester, const Offset(350, 350));
    expect(editor.selection.selectedNodeIds, [first.id, second.id]);
    await tester.tapAt(const Offset(700, 500));
    await tester.pumpAndSettle();
    await _rightClick(tester, const Offset(600, 400));
    expect(editor.selection.selectedNodeIds, [first.id, second.id]);
  });

  group('while editing text', () {
    Future<(EditorContext, Feature)> pumpEditing(WidgetTester tester) async {
      final rect = _rectangle(const Offset(100, 100));
      final editor = await _pumpEditor(
        tester,
        document: Document.fromFeatures([rect]),
        editing: rect,
      );
      editor.textEdit.draft = 'typed';
      return (editor, rect);
    }

    testWidgets('pressing the text field itself keeps the edit open', (
      tester,
    ) async {
      final (editor, _) = await pumpEditing(tester);
      final session = editor.textEdit.session;

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      expect(editor.textEdit.session, same(session));
      expect(editor.history.canUndo, isFalse);

      await tester.tapAt(const Offset(700, 500));
      await tester.pumpAndSettle();

      expect(editor.textEdit.session, isNull);
    });

    testWidgets('the edit is already committed when the press reaches the '
        'canvas', (tester) async {
      final rect = _rectangle(const Offset(100, 100));
      EditorContext? editor;
      final sessionsAtPress = <TextEditSession?>[];
      editor = await _pumpEditor(
        tester,
        document: Document.fromFeatures([rect]),
        editing: rect,
        // Below the text edit overlay, like the canvas, and above the tools.
        underlay: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => sessionsAtPress.add(editor!.textEdit.session),
        ),
      );

      await tester.tapAt(const Offset(600, 400));

      expect(sessionsAtPress, [null]);
    });

    testWidgets('a press claimed by a widget above the canvas is left alone', (
      tester,
    ) async {
      final claims = PointerClaims();
      final rect = _rectangle(const Offset(100, 100));
      final editor = await _pumpEditor(
        tester,
        document: Document.fromFeatures([rect]),
        claims: claims,
        overlay: Positioned(
          left: 500,
          top: 300,
          width: 200,
          height: 100,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: claims.claim,
          ),
        ),
      );
      editor.startTextEdit(EditTextEditSession.forFeature(rect));

      final gesture = await tester.startGesture(const Offset(550, 350));
      await gesture.moveTo(const Offset(900, 350));
      await gesture.up();
      await tester.pumpAndSettle();

      // Not committed by the press, and released again at pointer-up.
      expect(editor.textEdit.session, isNotNull);
    });

    testWidgets('dragging the shape commits first, then moves it', (
      tester,
    ) async {
      final (editor, rect) = await pumpEditing(tester);

      await tester.dragFrom(const Offset(110, 110), const Offset(200, 0));
      await tester.pumpAndSettle();

      expect(editor.textEdit.session, isNull);
      expect((rect.kind as FeatureKindRectangle).label, 'typed');
      expect(rect.origin, const Offset(300, 100));
    });
  });
}
