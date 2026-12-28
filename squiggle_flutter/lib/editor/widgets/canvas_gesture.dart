import 'dart:ui';

/// What a press on the canvas is currently doing.
sealed class CanvasGesture {
  const CanvasGesture();
}

/// No press is being handled.
final class NoGesture extends CanvasGesture {
  const NoGesture();
}

/// A primary press, which belongs to the active tool.
final class ToolGesture extends CanvasGesture {
  const ToolGesture();
}

/// A secondary press at [start] that opens the menu unless it becomes a drag.
final class SecondaryPress extends CanvasGesture {
  const SecondaryPress(this.start);

  final Offset start;
}

/// A secondary drag, which pans the canvas.
final class SecondaryPan extends CanvasGesture {
  const SecondaryPan();
}
