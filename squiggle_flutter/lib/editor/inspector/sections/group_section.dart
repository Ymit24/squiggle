import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/group_inspector_fields.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// The selected group's own properties.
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
  ) => GroupInspectorFields(
    // A new field per group, so its text never carries over to another.
    key: ValueKey(selection.singleGroup!.id),
    editorContext: editor,
    group: selection.singleGroup!,
  );
}
