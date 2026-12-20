import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_tooltip.dart';

class FillOpacitySelector extends StatelessWidget {
  const FillOpacitySelector({
    super.key,
    required this.opacity,
    required this.isMixed,
    required this.onChanged,
  });

  final double opacity;
  final bool isMixed;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final value = opacity.clamp(0.0, 1.0).toDouble();

    return SizedBox(
      height: inspectorControlHeight,
      child: Row(
        spacing: theme.spacing.panelLabelSpacing,
        children: [
          Expanded(
            child: SquiggleTooltip(
              label: 'Opacity',
              child: SliderTheme(
                data: const SliderThemeData(
                  trackHeight: 3,
                  thumbShape: RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                    elevation: 0,
                    pressedElevation: 0,
                  ),
                  overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
                ),
                child: Slider(
                  value: value,
                  onChanged: onChanged,
                  padding: EdgeInsets.zero,
                  activeColor: theme.colors.text,
                  inactiveColor: theme.colors.surface1,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              isMixed ? 'Mixed' : '${(value * 100).round()}%',
              maxLines: 1,
              textAlign: TextAlign.end,
              style: theme.typography.groupLabel,
            ),
          ),
        ],
      ),
    );
  }
}
