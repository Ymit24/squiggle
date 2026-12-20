import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/stroke_type_selector.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/stroke_type.dart';
import 'package:squiggle_flutter/models/style_value_serialization.dart';

class InspectorStrokeTypeField extends InspectorField<StrokeType> {
  InspectorStrokeTypeField({
    required super.fieldKey,
    required super.label,
    required StrokeType value,
    required ValueChanged<StrokeType> onTypeChanged,
  }) : super(
         group: InspectorGroup.stroke,
         values: [value],
         callbacks: [onTypeChanged],
       );

  @override
  bool get isHalfWidth => true;

  @override
  Object? encodeValue(StrokeType value) => value.name;

  @override
  StrokeType decodeValue(Object? raw) =>
      decodeStyleEnum(raw, StrokeType.values);

  @override
  Widget build(BuildContext context, void Function(StrokeType) onUpdate) =>
      StrokeTypeSelector(
        activeType: activeValue,
        isMixed: isMixed,
        onTypeSelected: onUpdate,
      );
}
