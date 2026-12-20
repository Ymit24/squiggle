import 'dart:math' as math;
import 'dart:ui';

/// A [rect] turned clockwise by [rotation] radians about its own center.
///
/// A node's frame is its unrotated bounds plus its rotation; selection chrome
/// and hit testing work in that frame.
class RotatedRect {
  const RotatedRect(this.rect, [this.rotation = 0]);

  final Rect rect;
  final double rotation;

  Offset get center => rect.center;

  /// The four corners, clockwise from the top-left.
  List<Offset> get corners => [
    toWorld(rect.topLeft),
    toWorld(rect.topRight),
    toWorld(rect.bottomRight),
    toWorld(rect.bottomLeft),
  ];

  /// The smallest axis-aligned rect holding the rotated rect.
  Rect get aabb {
    if (rotation == 0) return rect;
    final points = corners;
    return Rect.fromLTRB(
      points.map((p) => p.dx).reduce(math.min),
      points.map((p) => p.dy).reduce(math.min),
      points.map((p) => p.dx).reduce(math.max),
      points.map((p) => p.dy).reduce(math.max),
    );
  }

  RotatedRect inflate(double delta) =>
      RotatedRect(rect.inflate(delta), rotation);

  /// Where [point], given in the unrotated frame, lands in the world.
  Offset toWorld(Offset point) => _turn(point, rotation);

  /// Where world [point] sits in the unrotated frame.
  Offset toLocal(Offset point) => _turn(point, -rotation);

  /// Whether the rotated rect and [other] share any area.
  bool overlaps(Rect other) {
    if (rotation == 0) return rect.overlaps(other);
    if (!aabb.overlaps(other)) return false;
    // The rotated rect's own axes are the only other separating candidates.
    final local = [
      toLocal(other.topLeft),
      toLocal(other.topRight),
      toLocal(other.bottomRight),
      toLocal(other.bottomLeft),
    ];
    return _projectionsOverlap(local.map((p) => p.dx), rect.left, rect.right) &&
        _projectionsOverlap(local.map((p) => p.dy), rect.top, rect.bottom);
  }

  Offset _turn(Offset point, double angle) {
    if (angle == 0) return point;
    final delta = point - center;
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    return center +
        Offset(
          delta.dx * cos - delta.dy * sin,
          delta.dx * sin + delta.dy * cos,
        );
  }

  static bool _projectionsOverlap(
    Iterable<double> values,
    double low,
    double high,
  ) => values.reduce(math.min) < high && values.reduce(math.max) > low;
}

/// Turns [vector] clockwise by [angle] radians.
Offset rotateOffset(Offset vector, double angle) =>
    RotatedRect(Rect.zero, angle).toWorld(vector);

/// [angle] wrapped to (-pi, pi].
double normalizeAngle(double angle) {
  final wrapped = angle % (2 * math.pi);
  final signed = wrapped > math.pi ? wrapped - 2 * math.pi : wrapped;
  return signed <= -math.pi ? signed + 2 * math.pi : signed;
}
