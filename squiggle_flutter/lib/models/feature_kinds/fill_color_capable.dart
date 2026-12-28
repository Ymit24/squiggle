import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

const double defaultFillOpacity = 1;

mixin FillColorCapable {
  Color get fillColor;
  set fillColor(Color value);

  double get fillOpacity;
  set fillOpacity(double value);

  bool get hasVisibleFill => fillColor.a > 0 && fillOpacity > 0;

  /// Opacity affects only the fill; the stroke keeps its full strength.
  Color get fillPaintColor =>
      fillColor.withValues(alpha: fillColor.a * fillOpacity);

  InspectorField get fillColorField => InspectorColorField(
    fieldKey: 'fillColor',
    label: 'Fill Color',
    group: InspectorGroup.fill,
    value: fillColor,
    preset: InspectorColorPreset.fill,
    onColorChanged: (color) => fillColor = color,
  );

  InspectorField get fillOpacityField => InspectorFillOpacityField(
    fieldKey: 'fillOpacity',
    label: 'Fill Opacity',
    value: fillOpacity,
    onOpacityChanged: (opacity) => fillOpacity = opacity,
  );
}
