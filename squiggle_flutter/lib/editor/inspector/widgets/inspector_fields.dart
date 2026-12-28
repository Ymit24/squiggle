import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_groups.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

class InspectorFields extends StatelessWidget {
  const InspectorFields({
    super.key,
    required this.editorContext,
    required this.features,
  });

  final EditorContext editorContext;
  final List<Feature> features;

  @override
  Widget build(BuildContext context) => InspectorFieldGroups(
    fields: InspectorField.byKeyForFeatures(features).values,
    onChanged: _applyChanges,
  );

  void _applyChanges(InspectorChanges changes) =>
      editorContext.history.run('Inspector Update', (transaction) {
        transaction.watch(features);
        changes.forEach((field, value) => field.apply(value));
      });
}
