import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_shell.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_align_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_distribute_selector.dart';
import 'package:squiggle_flutter/editor/layout_commands.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Align and distribute controls for [unitCount] selected units.
class InspectorLayoutActions extends StatelessWidget {
  const InspectorLayoutActions({
    super.key,
    required this.editorContext,
    required this.unitCount,
  });

  final EditorContext editorContext;
  final int unitCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: context.squiggleTheme.spacing.panelSectionSpacing,
      children: [
        if (unitCount >= 2)
          InspectorFieldShell(
            label: "Align",
            child: NodeAlignSelector(
              onAlign: (alignment) => alignSelection(editorContext, alignment),
            ),
          ),
        if (unitCount >= 3)
          InspectorFieldShell(
            label: "Distribute",
            child: NodeDistributeSelector(
              onDistribute: (distribution) =>
                  distributeSelection(editorContext, distribution),
            ),
          ),
      ],
    );
  }
}
