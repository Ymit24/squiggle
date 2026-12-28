part of 'inspector_field.dart';

final class InspectorFillTypeField extends InspectorField<FillType> {
  InspectorFillTypeField({
    required super.fieldKey,
    required super.label,
    required FillType value,
    required ValueChanged<FillType> onTypeChanged,
  }) : super(
         group: InspectorGroup.fill,
         values: [value],
         callbacks: [onTypeChanged],
       );

  @override
  Object? encodeValue(FillType value) => value.name;

  @override
  FillType decodeValue(Object? raw) => decodeStyleEnum(raw, FillType.values);
}
