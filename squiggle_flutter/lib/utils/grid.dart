import 'package:flutter/widgets.dart';

const _gridUnit = 128.0;
const _minMajorScreenSize = 64.0;
const _maxMajorScreenSize = 160.0;

/// Display style for the world-space editor grid.
enum GridStyle {
  off,
  dots,
  lines;

  /// Parses a stored preference string, defaulting to [GridStyle.lines].
  static GridStyle fromPreference(String? value) => switch (value) {
    'off' || 'false' => GridStyle.off,
    'dots' => GridStyle.dots,
    'lines' || 'true' || null => GridStyle.lines,
    _ => GridStyle.lines,
  };
}

/// Paints a Unity-style adaptive world-space grid.
void paintAdaptiveGrid(
  Canvas canvas, {
  required Size size,
  required Offset location,
  required double zoom,
  required Color minorColor,
  required Color majorColor,
  GridStyle style = GridStyle.lines,
}) {
  if (zoom <= 0 || style == GridStyle.off) return;

  var majorCellSize = _gridUnit;
  var majorScreenSize = majorCellSize / zoom;

  while (majorScreenSize < _minMajorScreenSize) {
    majorCellSize *= 2;
    majorScreenSize *= 2;
  }
  while (majorScreenSize > _maxMajorScreenSize) {
    majorCellSize /= 2;
    majorScreenSize /= 2;
  }

  final minorCellSize = majorCellSize / 4;
  final firstMinorGridX = (location.dx / minorCellSize).floor() * minorCellSize;
  final firstMinorGridY = (location.dy / minorCellSize).floor() * minorCellSize;
  final visibleWorld = Rect.fromLTWH(
    location.dx,
    location.dy,
    size.width * zoom,
    size.height * zoom,
  );

  final minorPaint = Paint()
    ..color = minorColor
    ..style = PaintingStyle.fill;
  final majorPaint = Paint()
    ..color = majorColor
    ..style = PaintingStyle.fill;

  if (style == GridStyle.dots) {
    final minorDotRadius = zoom * 0.8;
    final majorDotRadius = zoom * 1.5;

    for (
      var x = firstMinorGridX;
      x < visibleWorld.right + minorCellSize;
      x += minorCellSize
    ) {
      final isMajorX =
          ((x / majorCellSize).round() * majorCellSize - x).abs() <
          minorCellSize / 100;
      for (
        var y = firstMinorGridY;
        y < visibleWorld.bottom + minorCellSize;
        y += minorCellSize
      ) {
        final isMajorY =
            ((y / majorCellSize).round() * majorCellSize - y).abs() <
            minorCellSize / 100;
        final isMajor = isMajorX && isMajorY;
        canvas.drawCircle(
          Offset(x, y),
          isMajor ? majorDotRadius : minorDotRadius,
          isMajor ? majorPaint : minorPaint,
        );
      }
    }
    return;
  }

  final minorLineWidth = zoom * 0.6;
  final majorLineWidth = zoom * 1.2;

  for (
    var x = firstMinorGridX;
    x < visibleWorld.right + minorCellSize;
    x += minorCellSize
  ) {
    final isMajor =
        ((x / majorCellSize).round() * majorCellSize - x).abs() <
        minorCellSize / 100;
    canvas.drawRect(
      Rect.fromLTWH(
        x,
        visibleWorld.top,
        isMajor ? majorLineWidth : minorLineWidth,
        visibleWorld.height,
      ),
      isMajor ? majorPaint : minorPaint,
    );
  }
  for (
    var y = firstMinorGridY;
    y < visibleWorld.bottom + minorCellSize;
    y += minorCellSize
  ) {
    final isMajor =
        ((y / majorCellSize).round() * majorCellSize - y).abs() <
        minorCellSize / 100;
    canvas.drawRect(
      Rect.fromLTWH(
        visibleWorld.left,
        y,
        visibleWorld.width,
        isMajor ? majorLineWidth : minorLineWidth,
      ),
      isMajor ? majorPaint : minorPaint,
    );
  }
}
