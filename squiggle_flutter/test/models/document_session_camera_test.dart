import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';

void main() {
  test('the session camera round trips through the stored body', () {
    final document = Document()
      ..session.camera.location = const Offset(-12.5, 40)
      ..session.camera.zoom = 0.25;

    final restored = Document.fromDataModel(
      data.Document.decode(document.toDataModel().encode()),
    );

    expect(
      restored.session.camera,
      Camera(location: const Offset(-12.5, 40), zoom: 0.25),
    );
  });

  test('sessions saved without a camera open at the origin, zoom 1', () {
    final legacy = data.DocumentSession.fromJson({'activeBrushId': 'scratch'});
    final partial = data.DocumentSession.fromJson({
      'camera': {'x': 5},
    });

    expect(Camera.fromDataModel(legacy.camera), Camera());
    expect(
      Camera.fromDataModel(partial.camera),
      Camera(location: const Offset(5, 0)),
    );
  });

  test('loading a document brings its camera and never keeps the last one', () {
    final editor = EditorContext(document: Document());
    addTearDown(editor.dispose);
    final viewed = Document()..session.camera.location = const Offset(30, 60);

    editor.loadDocument(viewed);
    expect(editor.camera.location, const Offset(30, 60));
    editor.panByScreenDelta(const Offset(10, 0));
    expect(viewed.session.camera.location, const Offset(30, 60));

    editor.loadDocument(Document());
    expect(editor.camera, Camera());
  });

  test('the camera records the viewport it was shown in', () {
    final editor = EditorContext(document: Document())
      ..viewportSize = const Size(800, 600);
    addTearDown(editor.dispose);
    editor.camera
      ..location = const Offset(10, 20)
      ..zoom = 2;

    final stored = Document.fromDataModel(
      data.Document.decode(editor.document.toDataModel().encode()),
    ).session.camera;
    expect(stored.visibleWorld, const Rect.fromLTWH(10, 20, 1600, 1200));

    editor.loadDocument(Document());
    expect(editor.camera.viewport, const Size(800, 600));
  });

  test('a camera never shown on screen assumes a default viewport', () {
    expect(Camera(zoom: 0.5).visibleWorld, const Rect.fromLTWH(0, 0, 640, 400));
  });
}
