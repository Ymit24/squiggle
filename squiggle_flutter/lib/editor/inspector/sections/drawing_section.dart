import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/brush_picker.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/divided_column.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/drawing_inspector_fields.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_titled_group.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

/// Brush and style for the next shape while a creation tool is active.
class DrawingSection extends InspectorSection {
  const DrawingSection();

  @override
  bool appliesTo(EditorContext editor, ResolvedSelection selection) =>
      selection.isEmpty && editor.drawingInspectorKind != null;

  @override
  Widget build(
    BuildContext context,
    EditorContext editor,
    ResolvedSelection selection,
  ) => DividedColumn(
    children: [
      InspectorTitledGroup(
        label: 'Brush',
        child: BrushPicker(
          editorContext: editor,
          imageRepository: context.read<ImageRepository>(),
        ),
      ),
      DrawingInspectorFields(
        editorContext: editor,
        kind: editor.drawingInspectorKind!,
      ),
    ],
  );
}
