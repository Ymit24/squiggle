import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

/// An optional capability for interactions that draw transient visuals.
abstract interface class PaintableEditorInteraction {
  void paint(
    Canvas canvas,
    Camera camera,
    EditorContext context,
    ImageRepository imageRepository,
  );
}

/// A focused piece of editor input behavior.
abstract class EditorInteraction {
  const EditorInteraction();

  void onPointerDown(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {}

  void onPointerMove(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {}

  void onPointerUp(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {}

  /// The pointer moved with no button pressed.
  ///
  /// This runs on every mouse move, so nothing repaints afterwards unless the
  /// interaction calls [EditorContext.notifyOverlayChanged].
  void onPointerHover(
    EditorContext context,
    Offset worldPosition,
    Camera camera, {
    required bool isShiftPressed,
    required bool isAltPressed,
  }) {}

  /// The pointer left the canvas.
  void onPointerExit(EditorContext context) {}

  void onDoubleClick(
    EditorContext context,
    Offset worldPosition,
    Camera camera,
  ) {}

  /// Returns whether the interaction handled [event].
  bool onKeyEvent(EditorContext context, KeyDownEvent event) => false;

  void deactivate(EditorContext context) {}
}
