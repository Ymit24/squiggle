import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:squiggle_flutter/database/daos/documents_dao.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/repositories/active_document_coordinator.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/utils/painting.dart';

/// Library thumbnails: PNGs of what each document's camera last showed, on a
/// transparent background. Drawn when first needed, then stored.
class DocumentThumbnails {
  const DocumentThumbnails({
    required this.documentsDao,
    required this.activeDocument,
    required this.images,
  });

  /// Pixel size of a thumbnail. Library cards show the same shape.
  static const size = Size(640, 480);

  final DocumentsDao documentsDao;
  final ActiveDocumentCoordinator activeDocument;
  final ImageRepository images;

  /// The thumbnail of document [id], or null if it is empty or missing.
  Future<Uint8List?> load(String id, Brightness brightness) async {
    final revision = documentsDao.revisionOf(id);
    final stored = await documentsDao.loadThumbnail(id, brightness);
    if (stored != null) return stored;
    // The document last edited is still in memory, with its real viewport.
    if (activeDocument.activeId == id && activeDocument.loadError == null) {
      final open = activeDocument.context;
      return _draw(id, open.document, brightness, open.viewport.size, revision);
    }
    final body = await documentsDao.load(id);
    if (body == null) return null;
    return _draw(
      id,
      Document.fromDataModel(body),
      brightness,
      Size.zero,
      revision,
    );
  }

  /// [view] grown about its center to the thumbnail's shape, so nothing the
  /// camera showed is cropped.
  static Rect frameFor(Rect view) => Rect.fromCenter(
    center: view.center,
    width: math.max(view.width, view.height * size.aspectRatio),
    height: math.max(view.height, view.width / size.aspectRatio),
  );

  /// Draws [document] as seen in [viewport], or in an assumed one if that is
  /// empty, and stores the result unless [id] changed since [revision].
  Future<Uint8List?> _draw(
    String id,
    Document document,
    Brightness brightness,
    Size viewport,
    int revision,
  ) async {
    if (document.nodes.isEmpty) return null;
    // Copied because an open document can be swapped for another one while
    // this waits for images.
    final nodes = document.nodes.toList();
    final camera = document.session.camera.copy();
    final frame = frameFor(
      camera.visibleWorld(viewport.isEmpty ? Camera.defaultViewport : viewport),
    );
    var picture = _record(nodes, frame, brightness);
    if (images.isLoading) {
      // Painting asked for images that are not decoded yet; wait for them
      // rather than store their placeholders.
      picture.dispose();
      await images.settled;
      picture = _record(nodes, frame, brightness);
    }
    final png = await _encode(picture);
    await documentsDao.saveThumbnail(
      id,
      camera.toDataModel(),
      brightness,
      png,
      revision: revision,
    );
    return png;
  }

  Picture _record(List<Node> nodes, Rect frame, Brightness brightness) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size)
      ..scale(size.width / frame.width)
      ..translate(-frame.left, -frame.top);
    paintNodesIn(canvas, frame, nodes, images, brightness);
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
