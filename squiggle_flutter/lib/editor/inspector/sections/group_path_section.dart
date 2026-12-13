import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/group_breadcrumb.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// Where the selection sits while a group is entered.
class GroupPathSection extends InspectorSection {
  const GroupPathSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      selection.enteredGroup != null;

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => GroupBreadcrumb(editorContext: editor, path: selection.enteredPath);
}
