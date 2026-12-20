import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// One block of the inspector panel. The panel shows every section that
/// applies to the current selection, in order.
abstract class InspectorSection {
  const InspectorSection();

  bool appliesTo(EditorContext editor, ResolvedSelection selection);

  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  );
}
