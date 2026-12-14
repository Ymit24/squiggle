import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview_frame.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

const _thumbnail = Size(280, 210);

Feature _rectangle(double x, double y, double side) => Feature(
  origin: Offset(x, y),
  size: Size.square(side),
  kind: FeatureKindRectangle(),
);

/// 20,000 shapes spread over a 200,000 x 100,000 canvas.
List<Node> _largeDocument() => [
  for (var i = 0; i < 20000; i++)
    _rectangle((i % 200) * 1000.0, (i ~/ 200) * 1000.0, 200),
];

Rect _onThumbnail(DocumentPreviewFrame frame, Rect world) => Rect.fromPoints(
  frame.offset + world.topLeft * frame.scale,
  frame.offset + world.bottomRight * frame.scale,
);

void main() {
  group('DocumentPreviewFrame', () {
    test('fits a very large document inside the thumbnail, centered', () {
      final nodes = _largeDocument();

      final frame = DocumentPreviewFrame.fit(nodes, _thumbnail);
      final content = _onThumbnail(frame, Node.boundsOf(nodes));

      expect((Offset.zero & _thumbnail).contains(content.topLeft), isTrue);
      expect((Offset.zero & _thumbnail).contains(content.bottomRight), isTrue);
      expect(content.center.dx, closeTo(_thumbnail.width / 2, 0.01));
      expect(content.center.dy, closeTo(_thumbnail.height / 2, 0.01));
    });

    test('bounds the work and keeps tiny nodes visible as markers', () {
      final frame = DocumentPreviewFrame.fit(_largeDocument(), _thumbnail);

      expect(frame.nodes, isEmpty);
      expect(frame.markers, hasLength(DocumentPreviewFrame.maxMarkers));
      expect(
        _onThumbnail(frame, frame.markers.first).shortestSide,
        greaterThanOrEqualTo(1.99),
      );
    });

    test('caps fully painted nodes, keeping paint order', () {
      final nodes = <Node>[
        for (var i = 0; i < 4000; i++) _rectangle(i % 10 * 50.0, 0, 40),
      ];

      final frame = DocumentPreviewFrame.fit(nodes, _thumbnail);
      final indexes = frame.nodes.map(nodes.indexOf).toList();

      expect(frame.nodes, hasLength(DocumentPreviewFrame.maxPaintedNodes));
      expect(indexes, [...indexes]..sort());
    });

    test('paints every node of a small document in full', () {
      final nodes = <Node>[_rectangle(0, 0, 100), _rectangle(45, 45, 10)];

      final frame = DocumentPreviewFrame.fit(nodes, _thumbnail);

      expect(frame.nodes, nodes);
      expect(frame.markers, isEmpty);
      expect(frame.scale, 0.5);
      expect(frame.offset, const Offset(115, 80));
    });
  });

  testWidgets('a large document draws a visible thumbnail', (tester) async {
    final images = ImageRepository();
    addTearDown(images.dispose);
    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        theme: SquiggleThemeData.dark(),
        home: Center(
          child: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox.fromSize(
              size: _thumbnail,
              child: DocumentPreview(
                nodes: _largeDocument(),
                imageRepository: images,
              ),
            ),
          ),
        ),
      ),
    );

    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final pixels = await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage();
      final bytes = (await image.toByteData())!;
      image.dispose();
      return bytes;
    });
    final marker = SquiggleTheme.dark.colors.subtext0.toARGB32();
    final markerRgba = (marker << 8 | 0xff) & 0xffffffff;
    final markerPixels = [
      for (var i = 0; i < pixels!.lengthInBytes; i += 4)
        if (pixels.getUint32(i) == markerRgba) i,
    ];

    expect(markerPixels.length, greaterThan(1000));
  });
}
