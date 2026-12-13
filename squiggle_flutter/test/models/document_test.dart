import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_id.dart';

void main() {
  group('Document node lookup', () {
    test('requireNodeById throws when the node does not exist', () {
      final document = Document();

      expect(
        () => document.requireNodeById(NodeId.newId(42)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Node with id 42 does not exist',
          ),
        ),
      );
    });
  });

  group('Document.nodeAtPoint', () {
    test('returns top-most feature at point', () {
      final doc = Document.fromFeatures([
        Feature(
          origin: const Offset(0, 0),
          size: const Size(100, 100),
          kind: FeatureKindRectangle(),
        ),
        Feature(
          origin: const Offset(50, 50),
          size: const Size(100, 100),
          kind: FeatureKindRectangle(),
        ),
      ]);

      final hit = doc.nodeAtPoint(const Offset(75, 75));

      expect(hit, isNotNull);
      expect(hit!.origin, const Offset(50, 50));
    });

    test('returns null when no feature contains point', () {
      final doc = Document.fromFeatures([
        Feature(
          origin: const Offset(0, 0),
          size: const Size(50, 50),
          kind: FeatureKindRectangle(),
        ),
      ]);

      expect(doc.nodeAtPoint(const Offset(200, 200)), isNull);
    });
  });

  group('Document Serde', () {
    group('Decode', () {
      test('Factory fromDataModel preserves feature order', () {
        final raw = data.Document(
          nodes: [
            _rawFeature(id: 1, type: 'rectangle'),
            _rawFeature(id: 2, type: 'circle'),
          ],
        );

        final document = Document.fromDataModel(raw);

        expect(document.nodes[0].id.value, 1);
        expect(
          (document.nodes[0] as Feature).kind,
          isA<FeatureKindRectangle>(),
        );
        expect(document.nodes[1].id.value, 2);
        expect((document.nodes[1] as Feature).kind, isA<FeatureKindCircle>());
      });
      test('Factory fromDataModel with non-empty document has correct nextFeatureId', () {
        final document = Document.fromDataModel(
          data.Document(
            nodes: [
              _rawFeature(id: 3, type: 'rectangle'),
              _rawFeature(id: 8, type: 'circle'),
            ],
          ),
        );

        expect(document.nextId, 9);
      });
    });
    group('Encode', () {
      test('toDataModel encodes all features', () {
        final document = Document.fromFeatures([
          Feature(
            id: NodeId.newId(4),
            origin: const Offset(1, 2),
            size: const Size(3, 4),
            kind: FeatureKindRectangle(),
          ),
          Feature(
            id: NodeId.newId(7),
            origin: const Offset(5, 6),
            size: const Size(8, 9),
            kind: FeatureKindCircle(),
          ),
        ]);
        document.name = 'Named document';

        final raw = document.toDataModel();

        expect(raw.name, 'Named document');
        expect(raw.nodes, hasLength(2));
        expect((raw.nodes[0] as data.Feature).id, 4);
        expect((raw.nodes[1] as data.Feature).id, 7);
      });
    });
  });

  group('Document mutations', () {
    test('addFeature assigns an id when feature has noId', () {
      final doc = Document();
      final feature = Feature(
        origin: const Offset(1, 2),
        size: const Size(3, 4),
        kind: FeatureKindRectangle(),
      );

      doc.addNode(feature);

      expect(feature.id, isNot(noId));
      expect(doc.nodes, [feature]);
    });

    test('removeFeature removes by id', () {
      final doc = Document.fromFeatures([
        Feature(
          origin: const Offset(0, 0),
          size: const Size(10, 10),
          kind: FeatureKindRectangle(),
        ),
      ]);
      final id = doc.nodes.first.id;

      doc.removeAll([id]);

      expect(doc.nodes, isEmpty);
    });

    test('replaceFrom replaces contents and next id', () {
      final doc = Document.fromFeatures([
        Feature(
          origin: const Offset(0, 0),
          size: const Size(10, 10),
          kind: FeatureKindRectangle(),
        ),
      ]);
      final replacement = Document.fromFeatures([
        Feature(
          origin: const Offset(5, 5),
          size: const Size(20, 20),
          kind: FeatureKindCircle(),
        ),
        Feature(
          origin: const Offset(30, 30),
          size: const Size(20, 20),
          kind: FeatureKindCircle(),
        ),
      ]);
      replacement.name = 'Replacement';

      doc.replaceFrom(replacement);

      expect(doc.nodes, hasLength(2));
      expect(doc.name, 'Replacement');
      expect(doc.nodes.first.origin, const Offset(5, 5));
      expect(doc.nextId, greaterThanOrEqualTo(2));
    });
  });
}

data.Feature _rawFeature({required int id, required String type}) =>
    data.Feature(
      id: id,
      originX: 0,
      originY: 0,
      width: 10,
      height: 20,
      content: {
        'type': type,
        'strokeColor': 0xFF000000,
        'fillColor': 0xFFFFFFFF,
        'strokeWidth': 1.0,
        'label': '',
        'labelFontSize': 24.0,
        'labelHorizontalAlignment': 'center',
        'labelVerticalAlignment': 'center',
      },
    );
