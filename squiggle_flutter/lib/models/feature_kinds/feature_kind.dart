import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_geometry.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/label_layout.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_binding.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/style_value_serialization.dart';
import 'package:squiggle_flutter/painting/fill_painter.dart';
import 'package:squiggle_flutter/painting/stroke_painter.dart';
import 'package:squiggle_flutter/painting/text_painter.dart' as text_painter;
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';
import 'package:squiggle_flutter/theme/squiggle_colors.dart';

export 'feature_action.dart';

part 'feature_kind_circle.dart';
part 'feature_kind_image.dart';
part 'feature_kind_polyline.dart';
part 'feature_kind_rectangle.dart';
part 'feature_kind_text.dart';

sealed class FeatureKind {
  /// Other nodes this shape refers to by id.
  Iterable<NodeId> get references => const [];

  Map<String, dynamic> toDataModel();

  /// Style fields for the inspector and brushes. With [feature], edits also
  /// keep that feature's geometry consistent with the new style.
  // TODO: port this to reflection
  Iterable<InspectorField> buildInspectorFields({Feature? feature}) {
    return [];
  }

  /// One-off commands for [feature], offered when every selected feature
  /// shares them.
  Iterable<FeatureAction> buildActions(Feature feature) => const [];

  FeatureKind clone();

  Rect boundsFor(Feature feature) => Rect.fromLTWH(
    feature.origin.dx,
    feature.origin.dy,
    feature.size.width,
    feature.size.height,
  );

  /// Whether [localPoint], given in the feature's unrotated frame, hits it.
  bool hitTest(Feature feature, Offset localPoint) =>
      boundsFor(feature).contains(localPoint);

  /// Whether the feature as drawn, rotation included, touches world [rect].
  bool intersectsRect(Feature feature, Rect rect) =>
      feature.frame().overlaps(rect);

  void applyBounds(Feature feature, Rect bounds) => feature.setBounds(bounds);

  /// Where a ray from the feature's center toward [localPoint] crosses this
  /// shape's outline, both in the feature's unrotated frame.
  Offset outlinePointToward(Feature feature, Offset localPoint) =>
      rectOutlinePointToward(boundsFor(feature), localPoint);

  /// See [Node.remapReferences].
  void remapReferences(NodeId? Function(NodeId id) remap) {}

  /// See [Node.followReferences].
  void followReferences(Feature feature, Document document) {}

  void paint(
    Feature feature,
    Canvas canvas,
    ImageRepository imageRepository, {
    Brightness brightness = Brightness.dark,
  });
}

FillType _fillTypeFromDataModel(Map<String, dynamic> content) =>
    decodeStyleEnum(
      content['fillType'],
      FillType.values,
      fallback: FillType.solid,
    );

double _fillOpacityFromDataModel(Map<String, dynamic> content) {
  if (!content.containsKey('fillOpacity')) return defaultFillOpacity;
  return decodeStyleNumber(content['fillOpacity']).clamp(0.0, 1.0).toDouble();
}

InspectorField _fillOpacityField(FillColorCapable kind) =>
    InspectorFillOpacityField(
      fieldKey: 'fillOpacity',
      label: 'Fill Opacity',
      value: kind.fillOpacity,
      onOpacityChanged: (opacity) => kind.fillOpacity = opacity,
    );

StrokeType _strokeTypeFromDataModel(Map<String, dynamic> content) =>
    decodeStyleEnum(
      content['strokeType'],
      StrokeType.values,
      fallback: StrokeType.solid,
    );

const double _labelFontSize = 24;
const double _labelPadding = 8;
const Color _labelColor = Color(0xFFFFFFFF);

Rect _paddedLabelBounds(Rect bounds) {
  final width = math.max(0.0, bounds.width - 2 * _labelPadding);
  final height = math.max(0.0, bounds.height - 2 * _labelPadding);
  return Rect.fromCenter(center: bounds.center, width: width, height: height);
}

Rect _inscribedLabelBounds(Rect bounds) => _paddedLabelBounds(
  Rect.fromCenter(
    center: bounds.center,
    width: bounds.width / math.sqrt2,
    height: bounds.height / math.sqrt2,
  ),
);

double _measuredLabelHeight(String label, double width) => text_painter
    .measureText(label, width: math.max(1, width), fontSize: _labelFontSize)
    .height;

void _growHeightToFitLabel(
  Feature feature,
  String label,
  Rect labelBounds, {
  double outerHeightScale = 1,
}) {
  if (label.isEmpty) return;
  final requiredHeight =
      (_measuredLabelHeight(label, labelBounds.width) + 2 * _labelPadding) *
      outerHeightScale;
  if (requiredHeight > feature.height) {
    feature.editFrame(() => feature.size = Size(feature.width, requiredHeight));
  }
}

double _doubleFromDataModel(Map<String, dynamic> content, String key) {
  return decodeStyleNumber(content[key]);
}

Color _colorFromDataModel(Map<String, dynamic> content, String key) {
  return decodeStyleColor(content[key]);
}

Offset _offsetFromDataModel(Object value) {
  final point = value as Map;
  return Offset((point['x'] as num).toDouble(), (point['y'] as num).toDouble());
}
