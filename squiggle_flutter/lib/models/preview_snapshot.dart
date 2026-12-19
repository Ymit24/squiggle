import 'dart:math' as math;
import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/feature.dart';

/// Most nodes a preview snapshot holds.
const maxPreviewNodes = 1500;

/// Of those, how many are reserved for the biggest nodes, which shape what a
/// thumbnail looks like.
const _largestKept = 500;
const _maxImages = 64;
const _maxStrokePoints = 200;
const _minStrokePoints = 8;
// Points shared between all strokes of one snapshot.
const _strokePointBudget = 20000;
const _maxTextLength = 200;

/// A stand-in for [document] whose size, and so the cost of drawing it, has a
/// ceiling however large the document is.
///
/// It is an ordinary document holding the session camera and a representative
/// subset of the nodes that camera shows, with oversized contents trimmed.
/// Groups and the rest of the session are dropped.
data.Document previewOf(data.Document document) {
  final camera = document.session.camera;
  final view = Camera.fromDataModel(camera).visibleWorld;
  final nodes = _representative([
    for (final node in document.nodes.cast<data.Feature>())
      if (_extentOf(node).overlaps(view)) node,
  ]);
  final images = _largestImages(nodes);
  final strokes = nodes.where((n) => n.content['localPoints'] != null).length;
  final points = (_strokePointBudget ~/ math.max(strokes, 1)).clamp(
    _minStrokePoints,
    _maxStrokePoints,
  );
  return data.Document(
    name: document.name,
    nodes: [for (final node in nodes) _trimmed(node, images, points)],
    session: data.DocumentSession(camera: camera),
  );
}

/// [previewOf] an encoded body, encoded; suitable for `compute`.
String previewFromBody(String body) =>
    previewOf(data.Document.decode(body)).encode();

/// At most [maxPreviewNodes] nodes in paint order: the largest, then an even
/// spread of the rest.
List<data.Feature> _representative(List<data.Feature> nodes) {
  if (nodes.length <= maxPreviewNodes) return nodes;

  final sides = [for (final node in nodes) _extentOf(node).longestSide];
  final bySize = List.generate(nodes.length, (i) => i)
    ..sort((a, b) => sides[b].compareTo(sides[a]));
  final kept = bySize.take(_largestKept).toSet();
  final rest = [
    for (var i = 0; i < nodes.length; i++)
      if (!kept.contains(i)) i,
  ];
  kept.addAll(_spread(rest, maxPreviewNodes - kept.length));
  return [for (final i in kept.toList()..sort()) nodes[i]];
}

/// The world rect [node] covers, read off the stored data because building a
/// model per node is too slow on every save of a large document. Strokes are
/// placed by their points, padded by half their width as they are drawn,
/// everything else by its own size.
Rect _extentOf(data.Feature node) {
  final points = node.content['localPoints'];
  if (points is! List || points.isEmpty) {
    return Rect.fromLTWH(node.originX, node.originY, node.width, node.height);
  }
  var left = double.infinity, top = double.infinity;
  var right = double.negativeInfinity, bottom = double.negativeInfinity;
  for (final point in points.cast<Map<dynamic, dynamic>>()) {
    final x = (point['x'] as num).toDouble();
    final y = (point['y'] as num).toDouble();
    left = math.min(left, x);
    right = math.max(right, x);
    top = math.min(top, y);
    bottom = math.max(bottom, y);
  }
  final halfWidth = ((node.content['strokeWidth'] as num?) ?? 1) / 2;
  return Rect.fromLTRB(
    left,
    top,
    right,
    bottom,
  ).shift(Offset(node.originX, node.originY)).inflate(halfWidth);
}

/// At most [limit] of [items], spread evenly and keeping their order.
List<T> _spread<T>(List<T> items, int limit) {
  if (items.length <= limit) return items;
  final stride = items.length / limit;
  return [for (var i = 0; i < limit; i++) items[(i * stride).floor()]];
}

/// Ids of the images worth decoding for a thumbnail.
Set<Object?> _largestImages(List<data.Feature> nodes) {
  final images = nodes.where((n) => n.content['type'] == 'image').toList()
    ..sort((a, b) => (b.width * b.height).compareTo(a.width * a.height));
  return {for (final n in images) n.content['imageId']}
      .take(_maxImages)
      .toSet();
}

data.Feature _trimmed(data.Feature node, Set<Object?> images, int points) =>
    data.Feature(
      id: node.id,
      originX: node.originX,
      originY: node.originY,
      width: node.width,
      height: node.height,
      content: _trimmedContent(node.content, images, points),
    );

Map<String, dynamic> _trimmedContent(
  Map<String, dynamic> content,
  Set<Object?> images,
  int points,
) {
  if (content['type'] == 'image' && !images.contains(content['imageId'])) {
    return FeatureKindRectangle().toDataModel();
  }
  return {
    ...content,
    if (content['localPoints'] case final List<dynamic> stroke
        when stroke.length > points)
      'localPoints': [..._spread(stroke, points - 1), stroke.last],
    for (final key in const ['text', 'label'])
      if (content[key] case final String text when text.length > _maxTextLength)
        key: text.substring(0, _maxTextLength),
  };
}
