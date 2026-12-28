import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/stroke_width_preset.dart';

/// Sample bar height in the width picker (not the canvas stroke width).
double _previewBarHeight(StrokeWidthPreset preset) => switch (preset) {
  StrokeWidthPreset.thin => 1.5,
  StrokeWidthPreset.medium => 3.5,
  StrokeWidthPreset.thick => 6,
};

class StrokeWidthSelector extends StatelessWidget {
  const StrokeWidthSelector({
    super.key,
    required this.activePreset,
    required this.isMixed,
    required this.onPresetSelected,
  });

  final StrokeWidthPreset? activePreset;
  final bool isMixed;
  final ValueChanged<StrokeWidthPreset> onPresetSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: StrokeWidthPreset.values,
    active: isMixed ? null : activePreset,
    tooltipFor: (preset) => switch (preset) {
      StrokeWidthPreset.thin => 'Thin',
      StrokeWidthPreset.medium => 'Medium',
      StrokeWidthPreset.thick => 'Thick',
    },
    onSelected: onPresetSelected,
    builder: (preset, color) => Container(
      width: 16,
      height: _previewBarHeight(preset),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1),
      ),
    ),
  );
}
