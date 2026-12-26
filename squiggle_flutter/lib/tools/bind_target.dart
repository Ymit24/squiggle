import 'dart:ui';

import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_binding.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// Screen distance outside a feature's frame that still snaps a line end to it.
const kBindSnapDistance = 8.0;

/// The top-most feature a line end at [worldPoint] binds to, if any. Open lines
/// are looked through: they are thin, so the shape below is what is meant.
/// Hitting [exclude] binds to nothing rather than to a feature beneath it.
Feature? bindTargetAt(
  EditorContext context,
  Offset worldPoint, {
  NodeId? exclude,
}) {
  final slop = context.camera.screenLengthToWorldLength(kBindSnapDistance);
  for (final feature in context.document.nodes.reversed.whereType<Feature>()) {
    if (!canBindTo(feature) || !_snapsAt(feature, worldPoint, slop)) continue;
    return feature.id == exclude ? null : feature;
  }
  return null;
}

bool _snapsAt(Feature feature, Offset worldPoint, double slop) {
  final frame = feature.frame();
  return frame.rect.inflate(slop).contains(frame.toLocal(worldPoint));
}
