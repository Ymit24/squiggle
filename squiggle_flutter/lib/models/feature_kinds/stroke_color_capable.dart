import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

mixin StrokeColorCapable {
  Color get strokeColor;
  set strokeColor(Color value);

  bool get hasVisibleStroke => strokeColor.a > 0;

  InspectorField get strokeColorField => InspectorColorField(
    fieldKey: 'strokeColor',
    label: 'Stroke Color',
    value: strokeColor,
    onColorChanged: (color) => strokeColor = color,
  );
}
