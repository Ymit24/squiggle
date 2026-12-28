part of 'inspector_field.dart';

final class InspectorVerticalTextAlignmentField
    extends InspectorField<TextVerticalAlignment> {
  InspectorVerticalTextAlignmentField({
    required super.fieldKey,
    required super.label,
    required TextVerticalAlignment value,
    required ValueChanged<TextVerticalAlignment> onTextAlignChanged,
  }) : super(
         group: InspectorGroup.text,
         values: [value],
         callbacks: [onTextAlignChanged],
       );

  @override
  Object? encodeValue(TextVerticalAlignment value) => value.name;

  @override
  TextVerticalAlignment decodeValue(Object? raw) =>
      decodeStyleEnum(raw, TextVerticalAlignment.values);
}

final class InspectorHorizontalTextAlignmentField
    extends InspectorField<TextHorizontalAlignment> {
  InspectorHorizontalTextAlignmentField({
    required super.fieldKey,
    required super.label,
    required TextHorizontalAlignment value,
    required ValueChanged<TextHorizontalAlignment> onTextAlignChanged,
  }) : super(
         group: InspectorGroup.text,
         values: [value],
         callbacks: [onTextAlignChanged],
       );

  @override
  Object? encodeValue(TextHorizontalAlignment value) => value.name;

  @override
  TextHorizontalAlignment decodeValue(Object? raw) =>
      decodeStyleEnum(raw, TextHorizontalAlignment.values);
}
