import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';

/// Actions for the selected group.
class GroupSection extends InspectorSection {
  const GroupSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      selection.singleGroup != null;

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => SquiggleButton(
    onPressed: () => ungroupSelectedNodes(editor),
    icon: Icons.layers_clear_outlined,
    label: 'Ungroup',
    variant: SquiggleButtonVariant.secondary,
  );
}
