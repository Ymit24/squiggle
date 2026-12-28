import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_control.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_shell.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

class InspectorFields extends StatelessWidget {
  const InspectorFields({
    super.key,
    required this.editorContext,
    required this.features,
  });

  final EditorContext editorContext;
  final List<Feature> features;

  @override
  Widget build(BuildContext context) {
    final spacing = context.squiggleTheme.spacing;
    final fields = InspectorField.byKeyForFeatures(features).values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: spacing.panelSectionSpacing,
      children: [
        for (final field in fields)
          InspectorFieldShell(
            label: field.label,
            child: InspectorFieldControl(
              field: field,
              onChanged: (value) => _update(field, value),
            ),
          ),
      ],
    );
  }

  void _update(InspectorField field, Object? value) =>
      editorContext.history.run('Inspector Update', (transaction) {
        transaction.watch(features);
        field.apply(value);
      });
}
