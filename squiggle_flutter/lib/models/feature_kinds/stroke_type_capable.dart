import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/stroke_type.dart';

mixin StrokeTypeCapable {
  StrokeType get strokeType;
  set strokeType(StrokeType value);

  InspectorField get strokeTypeField => InspectorStrokeTypeField(
    fieldKey: 'strokeType',
    label: 'Stroke Type',
    value: strokeType,
    onTypeChanged: (type) => strokeType = type,
  );
}
