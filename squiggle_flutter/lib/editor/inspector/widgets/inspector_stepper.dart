import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/alignment_swatch.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// A whole number with minus and plus buttons, kept at or above [min].
class InspectorStepper extends StatelessWidget {
  const InspectorStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 0,
    this.label,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int step;
  final int min;

  /// What the buttons change, for their tooltips.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final name = label ?? 'value';
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: theme.spacing.swatchGap,
      children: [
        AlignmentSwatch(
          icon: Icons.remove,
          tooltip: 'Decrease $name',
          isActive: false,
          enabled: value > min,
          onPressed: () => onChanged((value - step).clamp(min, value)),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: theme.typography.inputText,
          ),
        ),
        AlignmentSwatch(
          icon: Icons.add,
          tooltip: 'Increase $name',
          isActive: false,
          enabled: true,
          onPressed: () => onChanged(value + step),
        ),
      ],
    );
  }
}
