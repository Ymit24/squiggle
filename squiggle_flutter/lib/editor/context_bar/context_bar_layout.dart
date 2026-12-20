import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/theme/squiggle_spacing.dart';
import 'package:squiggle_flutter/tools/select_tool/rotation_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

/// Screen area of the selection box around [frame] with all of its handles.
Rect selectionChromeBounds(RotatedRect frame, Camera camera) {
  final box = frame.inflate(
    camera.screenLengthToWorldLength(
      kSelectionBoxPadding + kSelectionHandlePaintSize / 2,
    ),
  );
  final rotationHandle = camera.worldToScreen(
    RotationHandleUtil.position(frame, camera),
  );
  return camera
      .worldToScreenBounds(box.aabb)
      .expandToInclude(
        Rect.fromCircle(
          center: rotationHandle,
          radius: kRotationHandleHitRadius,
        ),
      );
}

/// Centers the bar over [centerX], above [avoid] or else below it, and keeps
/// it clear of the toolbar, the inspector panel, and the viewport's edges.
class ContextBarLayout extends SingleChildLayoutDelegate {
  const ContextBarLayout({required this.avoid, required this.centerX});

  static const _gap = 10.0;
  static const _toolbarBottom =
      kOverlayTop + kToolbarButtonSize + 2 * kToolbarPadding + 2;
  static const _panelRight = kOverlaySide + inspectorWidth;

  final Rect avoid;
  final double centerX;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.deflate(const EdgeInsets.all(kOverlaySide)).loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final right = math.max(
      kOverlaySide,
      size.width - kOverlaySide - childSize.width,
    );
    const besidePanel = _panelRight + _gap;
    // A narrow viewport has no room beside the panel, so overlap it instead.
    final left = besidePanel <= right ? besidePanel : kOverlaySide;
    return Offset(
      (centerX - childSize.width / 2).clamp(left, right),
      _top(size.height, childSize.height),
    );
  }

  @override
  bool shouldRelayout(ContextBarLayout oldDelegate) =>
      oldDelegate.avoid != avoid || oldDelegate.centerX != centerX;

  double _top(double viewportHeight, double height) {
    const highest = _toolbarBottom + _gap;
    final lowest = math.max(highest, viewportHeight - kOverlayTop - height);
    final above = avoid.top - _gap - height;
    if (above >= highest) return math.min(above, lowest);
    final below = avoid.bottom + _gap;
    return below <= lowest ? math.max(below, highest) : highest;
  }
}
