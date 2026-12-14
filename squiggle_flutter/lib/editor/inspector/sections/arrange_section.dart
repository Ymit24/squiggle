import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_layout_actions.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// Align and distribute, treating each selected group as one box.
class ArrangeSection extends InspectorSection {
  const ArrangeSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      selection.units.length >= 2;

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => InspectorLayoutActions(
    editorContext: editor,
    unitCount: selection.units.length,
  );
}
