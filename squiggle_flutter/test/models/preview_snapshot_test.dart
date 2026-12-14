import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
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

Iterable<data.Feature> _previewed(List<data.Feature> nodes) =>
    previewOf(data.Document(nodes: nodes)).nodes.cast<data.Feature>();

void main() {
  test('a small document is kept whole', () {
    final nodes = [_feature(1), _feature(2, x: 50)];

    expect(
      _previewed(nodes).map((n) => n.toJson()),
      nodes.map((n) => n.toJson()),
    );
  });

  test('a huge document keeps its extent, big nodes and paint order', () {
    final nodes = [for (var i = 0; i < 20000; i++) _feature(i + 1, x: i * 20)];
    nodes[12345] = _feature(12346, x: 100, side: 5000);

    final preview = _previewed(nodes).toList();
    final ids = preview.map((n) => n.id).toList();

    expect(preview, hasLength(maxPreviewNodes));
    expect(ids, contains(12346));
    expect(ids, [...ids]..sort());
    expect(
      Node.boundsOf(preview.map(Node.fromDataModel)),
      Node.boundsOf(nodes.map(Node.fromDataModel)),
    );
  });

  test('a stroke at the edge is found by its points', () {
    final nodes = [for (var i = 0; i < 2000; i++) _feature(i + 1, x: i * 20)];
    nodes[777] = _feature(
      778,
      side: 1,
      content: {
        'type': 'polyline',
        'localPoints': [
          {'x': 0, 'y': 0},
          {'x': -900, 'y': 0},
        ],
      },
    );

    expect(_previewed(nodes).map((n) => n.id), contains(778));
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
}
