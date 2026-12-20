import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';

void main() {
  test('the camera travels with the session but not in the stored body', () {
    final raw = (Document()..session.camera.zoom = 0.25).toDataModel();

    expect(Document.fromDataModel(raw).session.camera.zoom, 0.25);
    expect(data.Document.decode(raw.encode()).session.camera, isNull);
  });

  test('a document never viewed opens on content, not between clusters', () {
    Feature box(double x) => Feature(
      origin: Offset(x, 0),
      size: const Size(100, 100),
      kind: FeatureKindRectangle(),
    );
    final raw = Document.fromFeatures([
      for (final x in [0.0, 200.0, 90000.0, 90200.0]) box(x),
    ]).toDataModel();

    final opened = Document.fromDataModel(data.Document.decode(raw.encode()));

    expect(
      opened.session.camera.getNodesInViewport(opened, Camera.defaultViewport),
      isNotEmpty,
    );
    expect(Document.fromDataModel(data.Document()).session.camera, Camera());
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
}
