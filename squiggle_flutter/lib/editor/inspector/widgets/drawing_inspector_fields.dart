import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_commands.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_groups.dart';
import 'package:squiggle_flutter/models/feature.dart';

class DrawingInspectorFields extends StatelessWidget {
  const DrawingInspectorFields({
    super.key,
    required this.editorContext,
    required this.kind,
  });
  final EditorContext editorContext;
  final FeatureKind kind;

  @override
  Widget build(BuildContext context) => InspectorFieldGroups(
    fields: kind.buildInspectorFields(),
    onChanged: _updateBrush,
    overriddenKeys: editorContext.brushes.active.values.keys.toSet(),
    onReset: (keys) => keys.forEach(editorContext.brushes.clearField),
  );

  void _updateBrush(InspectorChanges changes) => changes.forEach(
    (field, value) => editorContext.brushes.setField(
      field.fieldKey,
      field.encodeValue(value),
    ),
  );
}
