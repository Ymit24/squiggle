import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show FlutterError, FlutterErrorDetails;
import 'package:squiggle_flutter/database/daos/documents_dao.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/utils/painting.dart';

/// Library thumbnails: PNGs of what each document's camera last showed, on a
/// transparent background. Drawn when first needed, then stored.
class DocumentThumbnails {
  const DocumentThumbnails({required this.documentsDao, required this.images});

  /// Pixel size of a thumbnail. Library cards show the same shape.
  static const size = Size(640, 480);

  final DocumentsDao documentsDao;
  final ImageRepository images;

  /// The thumbnail of document [id], or null if it is empty or missing.
  Future<Uint8List?> load(String id, Brightness brightness) async {
    final stored = await documentsDao.loadThumbnail(id, brightness);
    if (stored != null) return stored;
    final body = await documentsDao.load(id);
    if (body == null) return null;
    return _draw(
      id,
      Document.fromDataModel(body),
      brightness,
      Camera.defaultViewport,
    );
  }

  /// Draws the thumbnail of a [document] that is already open, saving [load]
  /// from reading it back. Does nothing if the stored one is still current.
  ///
  /// Failing is reported, not thrown: [load] tries again when it is needed.
  Future<void> refresh(
    String id,
    Document document,
    Brightness brightness,
    Size viewport,
  ) async {
    try {
      if (await documentsDao.loadThumbnail(id, brightness) != null) return;
      await _draw(id, document, brightness, viewport);
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'DocumentThumbnails',
        ),
      );
    }
  }

  /// [view] grown about its center to the thumbnail's shape, so nothing the
  /// camera showed is cropped.
  static Rect frameFor(Rect view) => Rect.fromCenter(
    center: view.center,
    width: math.max(view.width, view.height * size.aspectRatio),
    height: math.max(view.height, view.width / size.aspectRatio),
  );

  Future<Uint8List?> _draw(
    String id,
    Document document,
    Brightness brightness,
    Size viewport,
  ) async {
    if (document.nodes.isEmpty) return null;
    final camera = document.session.camera.copy();
    final frame = frameFor(camera.visibleWorld(viewport));
    var picture = _record(document, frame, brightness);
    if (images.isLoading) {
      // Painting asked for images that are not decoded yet; wait for them
      // rather than store their placeholders.
      picture.dispose();
      await images.settled;
      picture = _record(document, frame, brightness);
    }
    final png = await _encode(picture);
    await documentsDao.saveThumbnail(id, camera.toDataModel(), brightness, png);
    return png;
  }

  Picture _record(Document document, Rect frame, Brightness brightness) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size)
      ..scale(size.width / frame.width)
      ..translate(-frame.left, -frame.top);
    paintNodesIn(canvas, frame, document.nodes, images, brightness);
    return recorder.endRecording();
  }

  Future<Uint8List> _encode(Picture picture) async {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    picture.dispose();
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }
}
