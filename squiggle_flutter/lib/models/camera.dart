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
  Camera({this.location = Offset.zero, this.zoom = 1.0});

  factory Camera.fromDataModel(data.CameraView raw) =>
      Camera(location: Offset(raw.x, raw.y), zoom: raw.zoom);

  /// Viewport assumed when the real one is unknown, such as for a document
  /// that is not open.
  static const defaultViewport = Size(1280, 800);

  Offset location;
  double zoom;

  @override
  int get hashCode => Object.hash(location, zoom);

  Camera copy() => Camera(location: location, zoom: zoom);

  data.CameraView toDataModel() =>
      data.CameraView(x: location.dx, y: location.dy, zoom: zoom);

  /// The world-space area shown in a [viewport] of this screen size.
  Rect visibleWorld(Size viewport) => location & (viewport * zoom);

  /// Moves so that [world] is in the middle of [viewport].
  void centerOn(Offset world, Size viewport) =>
      location = world - viewport.center(Offset.zero) * zoom;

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
    final visible = visibleWorld(viewportSize);
    return document.nodes.where((node) => node.worldBounds().overlaps(visible));
  }
}
