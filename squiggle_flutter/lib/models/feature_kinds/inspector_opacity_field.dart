part of 'inspector_field.dart';

final class InspectorFillOpacityField extends InspectorField<double> {
  InspectorFillOpacityField({
    required super.fieldKey,
    required super.label,
    required double value,
    required ValueChanged<double> onOpacityChanged,
  }) : super(
         group: InspectorGroup.fill,
         values: [value],
         callbacks: [onOpacityChanged],
       );

  @override
  Object? encodeValue(double value) => value;

  @override
  double decodeValue(Object? raw) =>
      decodeStyleNumber(raw).clamp(0.0, 1.0).toDouble();
}
