import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/color_row.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_shell.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/style_value_serialization.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';

/// Which half of a preset the inspector shows as its color swatches.
enum InspectorColorPreset { stroke, fill }

class InspectorColorField extends InspectorField<Color> {
  InspectorColorField({
    required super.fieldKey,
    required super.label,
    required Color value,
    required ValueChanged<Color> onColorChanged,
    this.preset = InspectorColorPreset.stroke,
  }) : super(values: [value], callbacks: [onColorChanged]);

  final InspectorColorPreset preset;

  @override
  Object? encodeValue(Color value) => value.toARGB32();

  @override
  Color decodeValue(Object? raw) => decodeStyleColor(raw);

  @override
  InspectorFieldShell build(
    BuildContext context,
    void Function(Color) onUpdate,
  ) {
    final presets = stylePresetsFor(Theme.of(context).brightness);
    final colors = switch (preset) {
      InspectorColorPreset.stroke =>
        presets.map((item) => item.strokeColor).toList(),
      InspectorColorPreset.fill =>
        presets.map((item) => item.fillColor).toList(),
    };
    return InspectorFieldShell(
      label: label,
      child: ColorRow(
        presets: colors,
        names: presets.map((item) => item.name).toList(),
        activePresetIndex: null,
        noneEnabled: true,
        onPresetSelected: (index) => onUpdate(colors[index]),
      ),
    );
  }
}
