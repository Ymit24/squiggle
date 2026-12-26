import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/fill_type.dart';

mixin FillTypeCapable {
  FillType get fillType;
  set fillType(FillType value);

  InspectorField get fillTypeField => InspectorFillTypeField(
    fieldKey: 'fillType',
    label: 'Fill Type',
    value: fillType,
    onTypeChanged: (type) => fillType = type,
  );
}
