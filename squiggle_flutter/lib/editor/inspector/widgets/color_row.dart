import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/style_color_swatch.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// `#RRGGBB` for [color], ignoring alpha.
String hexColor(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// The palette. The first preset is "none".
class ColorRow extends StatelessWidget {
  const ColorRow({
    super.key,
    required this.presets,
    required this.names,
    required this.activePresetIndex,
    required this.onPresetSelected,
  });

  final List<Color> presets;

  /// Display name for each entry of [presets].
  final List<String> names;

  /// The current color, or null when it is mixed or not in the palette.
  final int? activePresetIndex;
  final ValueChanged<int> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    final gap = context.squiggleTheme.spacing.swatchGap;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final (index, color) in presets.indexed)
          StyleColorSwatch(
            color: index == 0 ? null : color,
            tooltip: names[index],
            tooltipDetail: index == 0 ? null : hexColor(color),
            isActive: activePresetIndex == index,
            onPressed: () => onPresetSelected(index),
          ),
      ],
    );
  }
}
