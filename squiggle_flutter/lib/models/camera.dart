import 'dart:ui';

import 'package:data_models/data_models.dart' as data;

import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/node.dart';

/// 2D camera mapping world coordinates to canvas-local screen space.
///
/// All [screen] arguments are pixels relative to the [DocumentCanvas] render
/// box (top-left is `(0, 0)`). Flutter layout offset is applied in paint, not
/// here.
class Camera {
  Camera({
    this.location = Offset.zero,
    this.zoom = 1.0,
    this.viewport = Size.zero,
  });

  factory Camera.fromDataModel(data.CameraView raw) => Camera(
    location: Offset(raw.x, raw.y),
    zoom: raw.zoom,
    viewport: Size(raw.width, raw.height),
  );

  /// Viewport assumed for a camera that was never shown on screen.
  static const defaultViewport = Size(1280, 800);

  Offset location;
  double zoom;

  /// Screen size of the viewport this camera was last shown in, or zero.
  /// Kept so the camera's view can be reproduced elsewhere, such as in a
  /// thumbnail. Not part of equality: resizing the window does not move it.
  Size viewport;

  /// The world-space area this camera shows.
  Rect get visibleWorld =>
      location & ((viewport.isEmpty ? defaultViewport : viewport) * zoom);

  @override
  int get hashCode => Object.hash(location, zoom);

  Camera copy() => Camera(location: location, zoom: zoom, viewport: viewport);

  data.CameraView toDataModel() => data.CameraView(
    x: location.dx,
    y: location.dy,
    zoom: zoom,
    width: viewport.width,
    height: viewport.height,
  );

  Offset worldToScreen(Offset world) {
    return (world - location) / zoom;
  }

  Size worldSizeToScreenSize(Size size) {
    return size / zoom;
  }

  double worldLengthToScreenLength(double length) {
    return length / zoom;
  }

  double screenLengthToWorldLength(double length) {
    return length * zoom;
  }

  Offset screenToWorld(Offset screen) {
    return screen * zoom + location;
  }

  void panByScreenDelta(Offset delta) {
    location -= delta * zoom;
  }

  void zoomToward(Offset anchor, double factor) {
    final prevZoom = zoom;
    zoom = (zoom * factor).clamp(0.05, 10.0);
    location += anchor * (prevZoom - zoom);
  }

  Rect worldToScreenBounds(Rect worldBounds) {
    final screenOrigin = worldToScreen(worldBounds.topLeft);
    final screenSize = worldSizeToScreenSize(worldBounds.size);
    return Rect.fromLTWH(
      screenOrigin.dx,
      screenOrigin.dy,
      screenSize.width,
      screenSize.height,
    );
  }

  Rect screenToWorldBounds(Rect screenBounds) {
    final worldOrigin = screenToWorld(screenBounds.topLeft);
    final worldSize = screenBounds.size * zoom;
    return Rect.fromLTWH(
      worldOrigin.dx,
      worldOrigin.dy,
      worldSize.width,
      worldSize.height,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is Camera && other.location == location && other.zoom == zoom;
  }

  Iterable<Node> getNodesInViewport(Document document, Size viewportSize) {
    if (viewportSize == Size.zero) {
      return [];
    }
    final visible = location & (viewportSize * zoom);
    return document.nodes.where((node) => node.bounds().overlaps(visible));
  }
}
