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

/// The whole of [_largeDocument], seen from far out.
const _wideView = Rect.fromLTWH(0, 0, 200000, 150000);

void main() {
  group('DocumentPreviewFrame', () {
    test('shows the camera view centered, filling the thumbnail', () {
      // A 16:10 editor view in a 4:3 card: the sides are cropped.
      const view = Rect.fromLTWH(1000, 2000, 1600, 1000);

      final frame = DocumentPreviewFrame.camera(const [], view, _thumbnail);
      final shown = _onThumbnail(frame, view);

      expect(shown.center, _thumbnail.center(Offset.zero));
      expect(shown.height, closeTo(_thumbnail.height, 0.001));
      expect(shown.width, greaterThan(_thumbnail.width));
    });

    test('draws only what the camera view shows', () {
      final inView = _rectangle(100, 100, 50);
      final cropped = _rectangle(-300, 100, 50);
      final offScreen = _rectangle(5000, 5000, 50);

      final frame = DocumentPreviewFrame.camera(
        [inView, cropped, offScreen],
        const Rect.fromLTWH(-320, 0, 1280, 800),
        _thumbnail,
      );

      expect(frame.nodes, [inView]);
      expect(frame.markers, isEmpty);
    });

    test('keeps tiny nodes visible as markers when zoomed far out', () {
      final frame = DocumentPreviewFrame.camera(
        _largeDocument(),
        _wideView,
        _thumbnail,
      );

      expect(frame.nodes, isEmpty);
      expect(frame.markers, isNotEmpty);
      expect(
        _onThumbnail(frame, frame.markers.first).shortestSide,
        greaterThanOrEqualTo(1.99),
      );
    });

    test('paints nodes in full at an ordinary zoom, in paint order', () {
      final nodes = <Node>[_rectangle(0, 0, 100), _rectangle(45, 45, 10)];

      final frame = DocumentPreviewFrame.camera(
        nodes,
        const Rect.fromLTWH(0, 0, 1120, 840),
        _thumbnail,
      );

      expect(frame.nodes, nodes);
      expect(frame.scale, 0.25);
      expect(frame.offset, Offset.zero);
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
                view: _wideView,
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
