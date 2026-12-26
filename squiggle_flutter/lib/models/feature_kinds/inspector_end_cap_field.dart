part of 'inspector_field.dart';

final class InspectorEndCapField extends InspectorField<LineEndCap> {
  InspectorEndCapField({
    required super.fieldKey,
    required super.label,
    required this.isStart,
    required LineEndCap value,
    required ValueChanged<LineEndCap> onEndCapChanged,
  }) : super(values: [value], callbacks: [onEndCapChanged]);
  final bool isStart;
  @override
  Object? encodeValue(LineEndCap value) => value.name;

  @override
  LineEndCap decodeValue(Object? raw) =>
      decodeStyleEnum(raw, LineEndCap.values);
}
