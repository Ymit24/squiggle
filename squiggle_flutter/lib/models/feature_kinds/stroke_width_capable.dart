import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

mixin StrokeWidthCapable {
  double get strokeWidth;
  set strokeWidth(double value);

  InspectorField get strokeWidthField => InspectorWidthField(
    fieldKey: 'strokeWidth',
    label: 'Stroke Width',
    value: strokeWidth,
    onWidthChanged: (width) => strokeWidth = width,
  );
}
