import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';

void main() {
  const quarterTurn = math.pi / 2;

  group('RotatedRect', () {
    test('turns points clockwise about the center', () {
      const frame = RotatedRect(Rect.fromLTWH(0, 0, 100, 20), quarterTurn);

      final turned = frame.toWorld(const Offset(100, 10));

      expect(turned.dx, closeTo(50, 1e-9));
      expect(turned.dy, closeTo(60, 1e-9));
      final back = frame.toLocal(turned);
      expect(back.dx, closeTo(100, 1e-9));
      expect(back.dy, closeTo(10, 1e-9));
    });

    test('aabb holds the rotated corners', () {
      const frame = RotatedRect(Rect.fromLTWH(0, 0, 100, 20), quarterTurn);

      final aabb = frame.aabb;

      expect(aabb.left, closeTo(40, 1e-9));
      expect(aabb.top, closeTo(-40, 1e-9));
      expect(aabb.width, closeTo(20, 1e-9));
      expect(aabb.height, closeTo(100, 1e-9));
    });

    test('overlaps ignores the corners the rotation empties', () {
      const frame = RotatedRect(Rect.fromLTWH(0, 0, 100, 100), math.pi / 4);

      // Inside the axis-aligned box but outside the diamond.
      expect(frame.overlaps(const Rect.fromLTWH(-1, -1, 10, 10)), isFalse);
      expect(frame.overlaps(const Rect.fromLTWH(40, 40, 10, 10)), isTrue);
      // Beyond the unrotated rect, inside the diamond's point.
      expect(frame.overlaps(const Rect.fromLTWH(115, 45, 10, 10)), isTrue);
    });

    test('normalizeAngle wraps into (-pi, pi]', () {
      expect(normalizeAngle(3 * math.pi), closeTo(math.pi, 1e-9));
      expect(normalizeAngle(-3 * math.pi / 2), closeTo(math.pi / 2, 1e-9));
      expect(normalizeAngle(0.5), closeTo(0.5, 1e-9));
    });
  });
}
