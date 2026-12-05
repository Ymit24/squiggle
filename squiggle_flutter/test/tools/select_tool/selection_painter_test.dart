import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_painter.dart';

const _screenBounds = Rect.fromLTWH(20, 20, 100, 60);

void main() {
  for (final zoom in [0.5, 2.0]) {
    test('selection box is the same size on screen at zoom $zoom', () async {
      final baseline = await _renderSelection(1, (canvas, camera, bounds) {
        SelectionPainter.paintSelectionBox(canvas, camera, bounds);
      });
      final zoomed = await _renderSelection(zoom, (canvas, camera, bounds) {
        SelectionPainter.paintSelectionBox(canvas, camera, bounds);
      });

      expect(_paintedPixelCount(baseline), greaterThan(0));
      expect(zoomed, equals(baseline));
    });

    test('marquee dashes are the same size on screen at zoom $zoom', () async {
      final baseline = await _renderSelection(1, (canvas, camera, bounds) {
        SelectionPainter.paintMarquee(canvas, camera, bounds);
      });
      final zoomed = await _renderSelection(zoom, (canvas, camera, bounds) {
        SelectionPainter.paintMarquee(canvas, camera, bounds);
      });

      expect(_paintedPixelCount(baseline), greaterThan(0));
      expect(zoomed, equals(baseline));
    });
  }
}

Future<Uint8List> _renderSelection(
  double zoom,
  void Function(Canvas canvas, Camera camera, Rect worldBounds) paint,
) async {
  final camera = Camera(zoom: zoom);
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.save();
  canvas.scale(1 / zoom);
  canvas.translate(-camera.location.dx, -camera.location.dy);
  paint(canvas, camera, camera.screenToWorldBounds(_screenBounds));
  canvas.restore();
  return _rasterize(recorder);
}

Future<Uint8List> _rasterize(PictureRecorder recorder) async {
  final picture = recorder.endRecording();
  final image = await picture.toImage(160, 120);
  final pixels = (await image.toByteData(format: ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List();
  image.dispose();
  picture.dispose();
  return pixels;
}

int _paintedPixelCount(Uint8List pixels) {
  var count = 0;
  for (var offset = 3; offset < pixels.length; offset += 4) {
    if (pixels[offset] != 0) count++;
  }
  return count;
}
