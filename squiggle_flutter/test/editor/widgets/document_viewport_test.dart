import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/widgets/document_viewport.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/pan_tool.dart';

import '../../support/test_database.dart';

void main() {
  testWidgets(
    'the canvas repaints for its own changes, not for a button over it',
    (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final tool = _PaintCountingTool();
      final context = EditorContext(document: Document())..setTool(tool);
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
                FilledButton(onPressed: () {}, child: const Text('Library')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      tool.paints = 0;

      final button = tester.getCenter(find.byType(FilledButton));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: button);
      await tester.pumpAndSettle();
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
}

class _PaintCountingTool extends PanTool {
  int paints = 0;

  @override
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository, {
    required Brightness brightness,
  }) => paints++;
}
