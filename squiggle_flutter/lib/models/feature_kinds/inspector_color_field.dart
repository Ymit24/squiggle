part of 'inspector_field.dart';

/// Which half of a preset the inspector shows as its color swatches.
enum InspectorColorPreset { stroke, fill }

final class InspectorColorField extends InspectorField<Color> {
  InspectorColorField({
    required super.fieldKey,
    required super.label,
    super.group = InspectorGroup.stroke,
    required Color value,
    required ValueChanged<Color> onColorChanged,
    this.preset = InspectorColorPreset.stroke,
  }) : super(values: [value], callbacks: [onColorChanged]);

  final InspectorColorPreset preset;

  @override
  Object? encodeValue(Color value) => value.toARGB32();

  @override
  Color decodeValue(Object? raw) => decodeStyleColor(raw);
}
