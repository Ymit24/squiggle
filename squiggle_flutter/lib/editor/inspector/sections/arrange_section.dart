import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_group_row.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_align_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_distribute_selector.dart';
import 'package:squiggle_flutter/editor/layout_commands.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// Align and distribute, treating each selected group as one box.
class ArrangeSection extends InspectorSection {
  const ArrangeSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      canAlignSelection(editor);

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => InspectorGroupRow(
    label: 'Align',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NodeAlignSelector(
          onAlign: (alignment) => alignSelection(editor, alignment),
        ),
        if (canDistributeSelection(editor))
          // Two buttons as wide as the six above them.
          FractionallySizedBox(
            widthFactor: 1 / 3,
            child: NodeDistributeSelector(
              onDistribute: (distribution) =>
                  distributeSelection(editor, distribution),
            ),
          ),
      ],
    ),
  );
}
