import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_id.dart';

void main() {
  group('Feature Serde', () {
    group('Decode', () {
      test('preserves the feature ID, origin and size', () {
        final feature = Feature.fromDataModel(_rawFeature('rectangle'));
        expect(feature.id.value, 42);
        expect(feature.origin, const Offset(12.5, -8.25));
        expect(feature.size, const Size(100.5, 200.25));
      });

      test('dispatches each type to its kind', () {
        for (final entry in {
          'rectangle': FeatureKindRectangle,
          'circle': FeatureKindCircle,
          'text': FeatureKindText,
          'polyline': FeatureKindPolyline,
          'image': FeatureKindImage,
        }.entries) {
          expect(
            Feature.fromDataModel(_rawFeature(entry.key)).kind.runtimeType,
            entry.value,
            reason: entry.key,
          );
        }
      });

      test('throws FormatException for an unknown feature kind', () {
        expect(
          () => Feature.fromDataModel(_rawFeature('unknown')),
          throwsA(isA<FormatException>()),
        );
      });
    });

    group('Encode', () {
      final features = <Feature>[
        Feature(
          id: NodeId.newId(42),
          origin: const Offset(12.5, -8.25),
          size: const Size(100.5, 200.25),
          kind: FeatureKindRectangle(),
        ),
        Feature(
          id: NodeId.newId(43),
          origin: const Offset(12.5, -8.25),
          size: const Size(100.5, 200.25),
          kind: FeatureKindCircle(),
        ),
        Feature(
          id: NodeId.newId(44),
          origin: const Offset(12.5, -8.25),
          size: const Size(100.5, 200.25),
          kind: FeatureKindText('text'),
        ),
        Feature(
          id: NodeId.newId(45),
          origin: const Offset(12.5, -8.25),
          size: const Size(100.5, 200.25),
          kind: FeatureKindPolyline([Offset.zero, Offset(1, 1)]),
        ),
        Feature(
          id: NodeId.newId(46),
          origin: const Offset(12.5, -8.25),
          size: const Size(100.5, 200.25),
          kind: FeatureKindImage('image-id'),
        ),
      ];

      test('emits the ID, origin and size', () {
        final raw = features.first.toDataModel();
        expect(raw.id, 42);
        expect(raw.originX, 12.5);
        expect(raw.originY, -8.25);
        expect(raw.width, 100.5);
        expect(raw.height, 200.25);
      });

      test('uses the correct content type', () {
        expect(
          [
            for (final feature in features)
              feature.toDataModel().content['type'],
          ],
          ['rectangle', 'circle', 'text', 'polyline', 'image'],
        );
      });
    });
  });

  test('copyWith deep-copies mutable kind data', () {
    final original = Feature(
      origin: Offset.zero,
      size: const Size(10, 10),
      kind: FeatureKindPolyline([Offset.zero, const Offset(10, 10)]),
    );
    final copy = original.copyWith();
    final copiedKind = copy.kind as FeatureKindPolyline;

    copiedKind
      ..strokeWidth = 4
      ..localPoints[1] = const Offset(5, 5);

    final originalKind = original.kind as FeatureKindPolyline;
    expect(originalKind.strokeWidth, defaultStrokeWidth);
    expect(originalKind.localPoints[1], const Offset(10, 10));
  });
}

data.Feature _rawFeature(String type) {
  final content = <String, dynamic>{
    'type': type,
    'strokeColor': 0xFF000000,
    'fillColor': 0xFFFFFFFF,
    'strokeWidth': 1.0,
  };
  if (type == 'rectangle' || type == 'circle') {
    content.addAll({
      'label': '',
      'labelFontSize': 24.0,
      'labelHorizontalAlignment': 'center',
      'labelVerticalAlignment': 'center',
    });
  } else if (type == 'text') {
    content.addAll({
      'contents': 'text',
      'sizing': 'auto',
      'fontSize': 16.0,
      'horizontalAlignment': 'left',
      'verticalAlignment': 'top',
    });
  } else if (type == 'polyline') {
    content['localPoints'] = [
      {'x': 0.0, 'y': 0.0},
      {'x': 1.0, 'y': 1.0},
    ];
  } else if (type == 'image') {
    content['imageId'] = 'image-id';
  }
  return data.Feature(
    id: 42,
    originX: 12.5,
    originY: -8.25,
    width: 100.5,
    height: 200.25,
    content: content,
  );
}
