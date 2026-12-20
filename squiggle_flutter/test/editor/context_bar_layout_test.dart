import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_layout.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';
import 'package:squiggle_flutter/theme/squiggle_spacing.dart';
import 'package:squiggle_flutter/tools/select_tool/rotation_handle_util.dart';

void main() {
  const viewport = Size(1280, 800);
  const bar = Size(420, 84);

  Rect place(Rect avoid, {Size viewport = viewport}) =>
      ContextBarLayout(
        avoid: avoid,
        centerX: avoid.center.dx,
      ).getPositionForChild(viewport, bar) &
      bar;

  test('sits centered above the selection', () {
    const selection = Rect.fromLTWH(600, 400, 200, 100);
    final placed = place(selection);
    expect(placed.center.dx, selection.center.dx);
    expect(placed.bottom, lessThan(selection.top));
  });

  test('drops below when the toolbar is in the way', () {
    const selection = Rect.fromLTWH(600, 100, 200, 100);
    expect(place(selection).top, greaterThan(selection.bottom));
  });

  test('stays in the viewport, clear of the toolbar and the panel', () {
    const panelRight = kOverlaySide + inspectorWidth;
    for (final selection in const [
      Rect.fromLTWH(0, 300, 50, 50),
      Rect.fromLTWH(1230, 300, 50, 50),
      Rect.fromLTWH(-500, -500, 3000, 3000),
      Rect.fromLTWH(600, 790, 200, 100),
      Rect.fromLTWH(600, -90, 200, 100),
    ]) {
      final placed = place(selection);
      expect(placed.left, greaterThan(panelRight), reason: '$selection');
      expect(placed.right, lessThanOrEqualTo(1260), reason: '$selection');
      expect(placed.top, greaterThanOrEqualTo(66), reason: '$selection');
      expect(placed.bottom, lessThanOrEqualTo(780), reason: '$selection');
    }
  });

  test('overlaps the panel only when there is no room beside it', () {
    const selection = Rect.fromLTWH(0, 300, 50, 50);
    expect(place(selection, viewport: const Size(600, 800)).left, 20);
  });

  test('leaves the rotation handle reachable at every angle and zoom', () {
    for (final zoom in [0.25, 1.0, 4.0]) {
      final camera = Camera(zoom: zoom);
      for (var turn = 0; turn < 8; turn++) {
        final frame = RotatedRect(
          Rect.fromLTWH(600 * zoom, 400 * zoom, 200 * zoom, 100 * zoom),
          turn * math.pi / 4,
        );
        final handle = camera.worldToScreen(
          RotationHandleUtil.position(frame, camera),
        );
        final placed = place(selectionChromeBounds(frame, camera));
        expect(
          placed.inflate(kRotationHandleHitRadius).contains(handle),
          isFalse,
          reason: 'zoom $zoom, turn $turn',
        );
      }
    }
  });
}
