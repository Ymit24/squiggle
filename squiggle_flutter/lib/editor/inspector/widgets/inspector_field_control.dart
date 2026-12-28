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

/// The color of [field] as the canvas draws it, or null when it is mixed.
Color? shownInspectorColor(InspectorColorField field, Brightness brightness) {
  if (field.isMixed) return null;
  return switch (field.preset) {
    InspectorColorPreset.stroke => resolveDocumentStrokeColor(
      field.activeValue,
      brightness,
    ),
    InspectorColorPreset.fill => resolveDocumentFillColor(
      field.activeValue,
      brightness,
    ),
  };
}

/// The control that edits the value [field] describes.
class InspectorFieldControl extends StatelessWidget {
  const InspectorFieldControl({
    super.key,
    required this.field,
    required this.onChanged,
    this.singleLine = false,
  });

  final InspectorField field;

  /// Called with a value of the type [field] holds.
  final ValueChanged<Object?> onChanged;

  /// Whether a palette keeps to one line instead of wrapping.
  final bool singleLine;

  @override
  Widget build(BuildContext context) => switch (field) {
    final InspectorColorField field => _colorRow(context, field),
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

  Widget _colorRow(BuildContext context, InspectorColorField field) {
    final brightness = Theme.of(context).brightness;
    final presets = stylePresetsFor(brightness);
    final colors = [
      for (final item in presets)
        switch (field.preset) {
          InspectorColorPreset.stroke => item.strokeColor,
          InspectorColorPreset.fill => item.fillColor,
        },
    ];
    return ColorRow(
      presets: colors,
      names: [for (final item in presets) item.name],
      activePresetIndex: _activeIndex(
        colors,
        shownInspectorColor(field, brightness),
      ),
      onPresetSelected: (index) => onChanged(colors[index]),
      singleLine: singleLine,
    );
  }

  int? _activeIndex(List<Color> colors, Color? shown) {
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
