import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_binding.dart';
import 'package:squiggle_flutter/tools/bind_target.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_painter.dart';

/// Tracks the features under the ends of a line being drawn, snaps the ends onto
/// them, and binds the finished line to them.
class LineEndSnapper {
  Feature? _start;
  Feature? _end;

  /// Whether ends skip snapping, from the latest pointer event's modifiers.
  /// Kept so a line finished from the keyboard still honours it.
  bool placeFreely = false;

  /// Shows where a line started at [worldPoint] would attach.
  void hover(EditorContext context, Offset worldPoint) {
    final target = placeFreely ? null : bindTargetAt(context, worldPoint);
    if (target == _start) return;
    _start = target;
    context.notifyOverlayChanged();
  }

  /// [points] with the ends moved onto the features beneath them. A closed
  /// shape has no ends to snap.
  List<Offset> snap(
    EditorContext context,
    List<Offset> points, {
    required bool isClosed,
  }) {
    if (placeFreely || isClosed) {
      clear();
      return points;
    }
    _start = bindTargetAt(context, points.first);
    _end = points.length < 2
        ? null
        : bindTargetAt(context, points.last, exclude: _start?.id);
    if (points.length < 2) return points;
    return resolveBoundEnds(points, start: _start, end: _end);
  }

  /// Binds [kind]'s ends to the features found by the last [snap].
  void bind(FeatureKindPolyline kind) {
    kind
      ..startBinding = _bindingTo(_start)
      ..endBinding = _bindingTo(_end);
  }

  void paint(Canvas canvas, Camera camera) {
    for (final target in {?_start, ?_end}) {
      SelectionPainter.paintHighlight(canvas, camera, target.frame());
    }
  }

  void clear() {
    _start = null;
    _end = null;
  }

  NodeBinding? _bindingTo(Feature? target) =>
      target == null ? null : NodeBinding(target.id);
}
