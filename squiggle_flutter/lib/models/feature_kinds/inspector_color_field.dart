import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/color_row.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/style_value_serialization.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';

/// Which half of a preset the inspector shows as its color swatches.
enum InspectorColorPreset { stroke, fill }

class InspectorColorField extends InspectorField<Color> {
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

  @override
  Widget build(BuildContext context, void Function(Color) onUpdate) =>
      buildPalette(context, onUpdate);

  Widget buildPalette(
    BuildContext context,
    void Function(Color) onUpdate, {
    bool singleLine = false,
  }) {
    final brightness = Theme.of(context).brightness;
    final presets = stylePresetsFor(brightness);
    final colors = [for (final item in presets) _colorOf(item)];
    return ColorRow(
      presets: colors,
      names: [for (final item in presets) item.name],
      activePresetIndex: _activeIndex(colors, brightness),
      onPresetSelected: (index) => onUpdate(colors[index]),
      singleLine: singleLine,
    );
  }

  /// The color as the canvas draws it, or null when the values are mixed.
  Color? shownColor(Brightness brightness) {
    if (isMixed) return null;
    return switch (preset) {
      InspectorColorPreset.stroke => resolveDocumentStrokeColor(
        activeValue,
        brightness,
      ),
      InspectorColorPreset.fill => resolveDocumentFillColor(
        activeValue,
        brightness,
      ),
    };
  }

  Color _colorOf(StylePreset item) => switch (preset) {
    InspectorColorPreset.stroke => item.strokeColor,
    InspectorColorPreset.fill => item.fillColor,
  };

  int? _activeIndex(List<Color> colors, Brightness brightness) {
    final shown = shownColor(brightness);
    if (shown == null) return null;
    if (shown.a == 0) return 0;
    final opaque = shown.withValues(alpha: 1);
    // New shapes are filled with pure black, which is not in the palette.
    final index = colors.indexOf(
      opaque == defaultFeatureFillColor ? blackPresetColor : opaque,
    );
    return index < 0 ? null : index;
  }
}
