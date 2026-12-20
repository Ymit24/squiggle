import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// A group of controls named once in the panel's left margin.
class InspectorGroupRow extends StatelessWidget {
  const InspectorGroupRow({
    super.key,
    required this.label,
    this.action,
    required this.child,
  });

  final String label;

  /// Optional control shown under the name.
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: inspectorGroupPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: theme.spacing.panelLabelSpacing,
        children: [
          SizedBox(
            width: inspectorLabelWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // As tall as a swatch, so the name lines up with the first row.
                SizedBox(
                  height: theme.spacing.swatchSize,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(label, style: theme.typography.groupLabel),
                  ),
                ),
                ?action,
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
