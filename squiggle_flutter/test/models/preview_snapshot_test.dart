import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/preview_snapshot.dart';

data.Feature _feature(
  int id, {
  double x = 0,
  double side = 10,
  Map<String, dynamic>? content,
}) => data.Feature(
  id: id,
  originX: x,
  originY: 0,
  width: side,
  height: side,
  content: content ?? FeatureKindRectangle().toDataModel(),
);

/// The camera the editor saves on first showing a document, in a 1280x800
/// window.
const _shown = data.CameraView(width: 1280, height: 800);

Iterable<data.Feature> _previewed(List<data.Feature> nodes) => previewOf(
  data.Document(
    nodes: nodes,
    session: const data.DocumentSession(camera: _shown),
  ),
).nodes.cast<data.Feature>();

void main() {
  test('a small document is kept whole', () {
    final nodes = [_feature(1), _feature(2, x: 50)];

    expect(
      _previewed(nodes).map((n) => n.toJson()),
      nodes.map((n) => n.toJson()),
    );
  });

  test('keeps the camera and only the nodes it shows', () {
    const camera = data.CameraView(x: 1000, zoom: 2, width: 500, height: 300);
    final nodes = [
      _feature(1),
      _feature(2, x: 1500),
      _feature(3, x: 1995),
      _feature(4, x: 2001),
    ];

    final preview = previewOf(
      data.Document(
        nodes: nodes,
        session: const data.DocumentSession(camera: camera),
      ),
    );

    expect(preview.session.camera.toJson(), camera.toJson());
    expect(preview.nodes.map((n) => n.id), [2, 3]);
  });

  test('a crowded view keeps its big nodes and paint order', () {
    final nodes = [
      for (var i = 0; i < 20000; i++) _feature(i + 1, x: (i % 100) * 12),
    ];
    nodes[12345] = _feature(12346, x: 100, side: 500);

    final preview = _previewed(nodes).toList();
    final ids = preview.map((n) => n.id).toList();

    expect(preview, hasLength(maxPreviewNodes));
    expect(ids, contains(12346));
    expect(ids, [...ids]..sort());
  });

  test('a stroke reaching into the view is found by its points', () {
    final stroke = _feature(
      1,
      x: -2000,
      side: 1,
      content: {
        'type': 'polyline',
        'localPoints': [
          {'x': 0, 'y': 0},
          {'x': 2100, 'y': 0},
        ],
      },
    );

    expect(_previewed([stroke]).map((n) => n.id), [1]);
  });

  test('long strokes and text are trimmed to a shared budget', () {
    final stroke = {
      'type': 'polyline',
      'localPoints': [
        for (var i = 0; i < 100000; i++) {'x': i, 'y': 0},
      ],
    };

    final preview = _previewed([
      _feature(1, content: stroke),
      _feature(2, content: {'type': 'text', 'text': 'a' * 100000}),
    ]).toList();
    final points = preview.first.content['localPoints'] as List;

    expect(points, hasLength(200));
    expect(points.last, {'x': 99999, 'y': 0});
    expect(preview.last.content['text'], hasLength(200));
  });

  test('only the largest images stay images', () {
    final preview = _previewed([
      for (var i = 1; i <= 100; i++)
        _feature(
          i,
          side: i.toDouble(),
          content: {'type': 'image', 'imageId': '$i'},
        ),
    ]);

    final images = preview.where((n) => n.content['type'] == 'image');

    expect(images.map((n) => n.id), [for (var i = 37; i <= 100; i++) i]);
  });

  // TEMPORARY: remove with `_savedOrFitted` in preview_snapshot.dart.
  group('documents saved before cameras recorded their viewport', () {
    test('are framed to show all of their content', () {
      final nodes = [_feature(1, x: 50000), _feature(2, x: 60000)];

      final preview = previewOf(data.Document(nodes: nodes));
      final view = Camera.fromDataModel(preview.session.camera).visibleWorld;

      expect(preview.nodes.map((n) => n.id), [1, 2]);
      expect(view.contains(const Offset(50000, 0)), isTrue);
      expect(view.contains(const Offset(60010, 10)), isTrue);
    });

    test('keep the default view when empty', () {
      final preview = previewOf(const data.Document());

      expect(preview.session.camera.toJson(), const data.CameraView().toJson());
    });
  });
}
