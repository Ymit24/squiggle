import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/color_row.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/fill_opacity_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/fill_type_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/font_size_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/line_end_cap_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/stroke_type_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/stroke_width_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_horizontal_alignment_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_vertical_alignment_selector.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';

/// The control that edits the value [field] describes.
class InspectorFieldControl extends StatelessWidget {
  const InspectorFieldControl({
    super.key,
    required this.field,
    required this.onChanged,
  });

  final InspectorField field;

  /// Called with a value of the type [field] holds.
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) => switch (field) {
    InspectorColorField(:final preset) => _colorRow(context, preset),
    InspectorFillTypeField(:final activeValue, :final isMixed) =>
      FillTypeSelector(
        activeType: activeValue,
        isMixed: isMixed,
        onTypeSelected: onChanged,
      ),
    InspectorFillOpacityField(:final activeValue, :final isMixed) =>
      FillOpacitySelector(
        opacity: activeValue,
        isMixed: isMixed,
        onChanged: onChanged,
      ),
    InspectorStrokeTypeField(:final activeValue, :final isMixed) =>
      StrokeTypeSelector(
        activeType: activeValue,
        isMixed: isMixed,
        onTypeSelected: onChanged,
      ),
    InspectorWidthField(:final activeValue, :final isMixed) =>
      StrokeWidthSelector(
        activePreset: StrokeWidthPreset.fromWidth(activeValue),
        isMixed: isMixed,
        onPresetSelected: (preset) => onChanged(preset.width),
      ),
    InspectorEndCapField(:final activeValue, :final isMixed, :final isStart) =>
      LineEndCapSelector(
        activeEndCap: activeValue,
        isMixed: isMixed,
        isStart: isStart,
        onEndCapSelected: onChanged,
      ),
    InspectorFontSizeField(:final activeValue, :final isMixed) =>
      FontSizeSelector(
        activePreset: FontSizePreset.fromSize(activeValue),
        isMixed: isMixed,
        onPresetSelected: (preset) => onChanged(preset.size),
      ),
    InspectorVerticalTextAlignmentField(:final activeValue, :final isMixed) =>
      TextVerticalAlignmentSelector(
        activeAlignment: activeValue,
        isMixed: isMixed,
        onAlignmentSelected: onChanged,
      ),
    InspectorHorizontalTextAlignmentField(:final activeValue, :final isMixed) =>
      TextHorizontalAlignmentSelector(
        activeAlignment: activeValue,
        isMixed: isMixed,
        onAlignmentSelected: onChanged,
      ),
  };

  Widget _colorRow(BuildContext context, InspectorColorPreset preset) {
    final presets = stylePresetsFor(Theme.of(context).brightness);
    final colors = [
      for (final item in presets)
        switch (preset) {
          InspectorColorPreset.stroke => item.strokeColor,
          InspectorColorPreset.fill => item.fillColor,
        },
    ];
    return ColorRow(
      presets: colors,
      names: [for (final item in presets) item.name],
      activePresetIndex: null,
      noneEnabled: true,
      onPresetSelected: (index) => onChanged(colors[index]),
    );
  }
}
