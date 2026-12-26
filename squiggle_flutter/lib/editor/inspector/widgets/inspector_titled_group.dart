import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// A group of controls with its name above them.
class InspectorTitledGroup extends StatelessWidget {
  const InspectorTitledGroup({
    super.key,
    required this.label,
    this.action,
    required this.child,
  });

  final String label;

  /// Optional control at the far end of the name.
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: inspectorGroupPadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: inspectorRowGap,
      children: [
        // As tall as an action, so that showing one does not move the controls.
        SizedBox(
          height: inspectorTitleHeight,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: context.squiggleTheme.typography.groupLabel,
                ),
              ),
              ?action,
            ],
          ),
        ),
        child,
      ],
    ),
  );
}
