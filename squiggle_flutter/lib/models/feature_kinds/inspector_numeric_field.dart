part of 'inspector_field.dart';

final class InspectorWidthField extends InspectorField<double> {
  InspectorWidthField({
    required super.fieldKey,
    required super.label,
    required double value,
    required ValueChanged<double> onWidthChanged,
  }) : super(
         group: InspectorGroup.stroke,
         values: [value],
         callbacks: [onWidthChanged],
       );

  @override
  Object? encodeValue(double value) => value;

  @override
  double decodeValue(Object? raw) => _decodePositiveNumber(raw);
}

final class InspectorFontSizeField extends InspectorField<double> {
  InspectorFontSizeField({
    required super.fieldKey,
    required super.label,
    required double value,
    required ValueChanged<double> onFontSizeChanged,
  }) : super(
         group: InspectorGroup.text,
         values: [value],
         callbacks: [onFontSizeChanged],
       );

  @override
  Object? encodeValue(double value) => value;

  @override
  double decodeValue(Object? raw) => _decodePositiveNumber(raw);
}

double _decodePositiveNumber(Object? raw) {
  final value = decodeStyleNumber(raw);
  if (value <= 0) throw const FormatException('Expected a positive number.');
  return value;
}
