part of 'inspector_field.dart';

final class InspectorStrokeTypeField extends InspectorField<StrokeType> {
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
  Object? encodeValue(StrokeType value) => value.name;

  @override
  StrokeType decodeValue(Object? raw) =>
      decodeStyleEnum(raw, StrokeType.values);
}
