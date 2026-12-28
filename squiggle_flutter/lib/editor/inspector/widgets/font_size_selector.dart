import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/font_size_preset.dart';

class FontSizeSelector extends StatelessWidget {
  const FontSizeSelector({
    super.key,
    required this.activePreset,
    required this.isMixed,
    required this.onPresetSelected,
  });

  final FontSizePreset? activePreset;
  final bool isMixed;
  final ValueChanged<FontSizePreset> onPresetSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: FontSizePreset.values,
    active: isMixed ? null : activePreset,
    tooltipFor: (preset) => switch (preset) {
      FontSizePreset.small => 'Small',
      FontSizePreset.medium => 'Medium',
      FontSizePreset.large => 'Large',
    },
    onSelected: onPresetSelected,
    builder: (preset, color) => Text(switch (preset) {
      FontSizePreset.small => 'S',
      FontSizePreset.medium => 'M',
      FontSizePreset.large => 'L',
    }, style: TextStyle(color: color, fontSize: 12, height: 1)),
  );
}
