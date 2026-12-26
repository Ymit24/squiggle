import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:squiggle_flutter/editor/fling_controller.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';

/// The view onto a document: its camera, the size of the viewport it fills,
/// and any motion still moving it.
///
/// Camera moves go through here, so that listeners always hear about them and
/// anything can start or stop a motion without knowing the viewport widget.
class ViewportController extends ChangeNotifier {
  ViewportController(this._document);

  final Document _document;
  late final _fling = FlingController(onPan: panBy);

  /// Size in screen pixels, written by the viewport widget.
  Size size = Size.zero;

  /// World-space camera. It belongs to the document's session, so loading a
  /// document brings its own view along.
  Camera get camera => _document.session.camera;

  /// World point in the middle of the viewport, or null before it has a size.
  Offset? get center =>
      size == Size.zero ? null : camera.screenToWorld(size.center(Offset.zero));

  void panBy(Offset screenDelta) {
    camera.panByScreenDelta(screenDelta);
    notifyListeners();
  }

  /// Zooms by [factor], keeping the world under [screenAnchor] in place.
  void zoomToward(Offset screenAnchor, double factor) {
    camera.zoomToward(screenAnchor, factor);
    notifyListeners();
  }

  void moveTo({required Offset location, required double zoom}) {
    camera
      ..location = location
      ..zoom = zoom;
    notifyListeners();
  }

  /// Ends any motion and puts [world] in the middle of the viewport.
  void centerOn(Offset world) {
    stopMotion();
    camera.centerOn(world, size);
    notifyListeners();
  }

  /// Keeps panning at [velocity], in screen pixels per second, slowing down.
  void fling(Offset velocity) => _fling.fling(velocity);

  void stopMotion() => _fling.stop();

  @override
  void dispose() {
    _fling.dispose();
    super.dispose();
  }
}
