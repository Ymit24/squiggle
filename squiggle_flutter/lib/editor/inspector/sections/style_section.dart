import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_fields.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';

/// Style fields for every selected feature, including those inside selected
/// groups. Fields whose values differ show as mixed.
class StyleSection extends InspectorSection {
  const StyleSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      selection.features.isNotEmpty;

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => InspectorFields(editorContext: editor, features: selection.features);
}
