import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/auto_layout_inspector_fields.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// Auto layout for the selected group.
class AutoLayoutSection extends InspectorSection {
  const AutoLayoutSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      selection.singleGroup != null;

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => AutoLayoutInspectorFields(
    editorContext: editor,
    group: selection.singleGroup!,
  );
}
