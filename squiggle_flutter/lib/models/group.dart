import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

class Group extends Node with NodeContainer {
  Group({super.id, required List<Node> children, required super.origin}) {
    for (final child in children) {
      insert(child);
    }
  }

  factory Group.fromDataModel(data.Group raw) => Group(
    id: NodeId.newId(raw.id),
    origin: Offset(raw.originX, raw.originY),
    children: raw.children.map(Node.fromDataModel).toList(),
  );

  @override
  Rect localBounds() => Node.localBoundsOfNodes(children).shift(origin);

  @override
  Group copyWith({NodeId? id, Offset? origin}) => Group(
    id: id ?? this.id,
    origin: origin ?? this.origin,
    children: children
        .map((child) => child.copyWith(id: id == noId ? noId : null))
        .toList(),
  );

  @override
  data.Group toDataModel() => data.Group(
    id: id.value,
    originX: origin.dx,
    originY: origin.dy,
    children: children.map((child) => child.toDataModel()).toList(),
  );

  @override
  void restoreFromDataModel(data.Node raw) {
    if (raw is! data.Group || raw.id != id.value) {
      throw ArgumentError.value(raw, 'raw', 'Group snapshot does not match');
    }
    final restored = raw.children.map(Node.fromDataModel).toList();
    removeAll(children.map((child) => child.id));
    for (final child in restored) {
      insert(child);
    }
    origin = Offset(raw.originX, raw.originY);
  }

  @override
  bool intersectsRect(Rect rect) {
    return localBounds().overlaps(rect);
  }

  @override
  bool hitTest(Offset worldPoint) {
    return localBounds().contains(worldPoint);
  }

  @override
  void paint(
    Canvas canvas,
    ImageRepository imageRepository, {
    Rect? visibleWorld,
    Brightness brightness = Brightness.dark,
  }) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    final childVisible = visibleWorld?.shift(-origin);
    for (final child in children) {
      if (childVisible != null && !child.localBounds().overlaps(childVisible)) {
        continue;
      }
      child.paint(
        canvas,
        imageRepository,
        visibleWorld: childVisible,
        brightness: brightness,
      );
    }
    canvas.restore();
  }

  @override
  void resize(Rect bounds) {
    final childBounds = Node.localBoundsOfNodes(children);
    final scaleX = childBounds.width == 0
        ? 1.0
        : bounds.width / childBounds.width;
    final scaleY = childBounds.height == 0
        ? 1.0
        : bounds.height / childBounds.height;

    for (final child in children) {
      final current = child.localBounds();
      child.resize(
        Rect.fromLTWH(
          (current.left - childBounds.left) * scaleX,
          (current.top - childBounds.top) * scaleY,
          current.width * scaleX,
          current.height * scaleY,
        ),
      );
    }
    origin = bounds.topLeft;
  }
}
