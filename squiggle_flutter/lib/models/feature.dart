import 'package:data_models/data_models.dart' as data;
import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature_kinds/feature_kind.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

export 'feature_kinds/feature_kind.dart';
export 'feature_kinds/fill_color_capable.dart';
export 'feature_kinds/fill_type_capable.dart';
export 'feature_kinds/label_capable.dart';
export 'feature_kinds/stroke_color_capable.dart';
export 'feature_kinds/stroke_type_capable.dart';
export 'feature_kinds/stroke_width_capable.dart';
export 'fill_type.dart';
export 'font_size_preset.dart';
export 'line_end_cap.dart';
export 'stroke_type.dart';
export 'stroke_width_preset.dart';
export 'text_alignment.dart';
export 'text_sizing.dart';

/// A drawable shape or label in world space.
class Feature extends Node {
  Feature({
    super.id,
    required super.origin,
    super.groupId,
    super.rotation,
    required this.size,
    required this.kind,
  });

  factory Feature.fromDataModel(data.Feature raw) {
    final content = raw.content;
    final FeatureKind kind = switch (content['type']) {
      'rectangle' => FeatureKindRectangle.fromDataModel(content),
      'circle' => FeatureKindCircle.fromDataModel(content),
      'text' => FeatureKindText.fromDataModel(content),
      'polyline' => FeatureKindPolyline.fromDataModel(content),
      'image' => FeatureKindImage.fromDataModel(content),
      _ => throw FormatException('Unknown feature kind: ${content['type']}'),
    };

    return Feature(
      id: NodeId.newId(raw.id),
      origin: Offset(raw.originX, raw.originY),
      groupId: raw.groupId == null ? null : NodeId.newId(raw.groupId!),
      rotation: raw.rotation,
      size: Size(raw.width, raw.height),
      kind: kind,
    );
  }

  Size size;
  FeatureKind kind;

  /// Set while the inline editor is drawing this feature's label in its place.
  /// Transient: never persisted or cloned.
  bool hideLabel = false;

  double get width => size.width;

  double get height => size.height;

  @override
  Iterable<NodeId> get references => kind.references;

  @override
  data.Feature toDataModel() {
    return data.Feature(
      id: id.value,
      originX: origin.dx,
      originY: origin.dy,
      groupId: groupId?.value,
      rotation: rotation,
      width: size.width,
      height: size.height,
      content: kind.toDataModel(),
    );
  }

  @override
  void restoreFromDataModel(data.Node raw) {
    if (raw is! data.Feature || raw.id != id.value) {
      throw ArgumentError.value(raw, 'raw', 'Feature snapshot does not match');
    }
    final restored = Feature.fromDataModel(raw);
    origin = restored.origin;
    groupId = restored.groupId;
    rotation = restored.rotation;
    size = restored.size;
    kind = restored.kind;
  }

  @override
  Rect bounds() => kind.boundsFor(this);

  @override
  void resize(Rect bounds) => kind.applyBounds(this, bounds);

  void setBounds(Rect bounds) {
    origin = bounds.topLeft;
    size = bounds.size;
  }

  @override
  bool hitTest(Offset worldPoint) =>
      kind.hitTest(this, frame().toLocal(worldPoint));

  /// Where a ray from the center toward [worldPoint] crosses the outline as
  /// drawn, rotation included.
  Offset outlinePointToward(Offset worldPoint) {
    final frame = this.frame();
    return frame.toWorld(
      kind.outlinePointToward(this, frame.toLocal(worldPoint)),
    );
  }

  @override
  void remapReferences(NodeId? Function(NodeId id) remap) =>
      kind.remapReferences(remap);

  @override
  void followReferences(Document document) =>
      kind.followReferences(this, document);

  @override
  bool intersectsRect(Rect rect) => kind.intersectsRect(this, rect);

  @override
  Feature copyWith({
    NodeId? id,
    Offset? origin,
    Size? size,
    FeatureKind? kind,
  }) => Feature(
    id: id ?? this.id,
    origin: origin ?? this.origin,
    groupId: groupId,
    rotation: rotation,
    size: size ?? this.size,
    kind: (kind ?? this.kind).clone(),
  );

  @override
  void paint(
    Canvas canvas,
    ImageRepository imageRepository, {
    Brightness brightness = Brightness.dark,
  }) {
    if (rotation == 0) {
      return kind.paint(this, canvas, imageRepository, brightness: brightness);
    }
    final center = this.center();
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(rotation)
      ..translate(-center.dx, -center.dy);
    kind.paint(this, canvas, imageRepository, brightness: brightness);
    canvas.restore();
  }
}
