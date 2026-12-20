import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

/// New values keyed by the field they belong to.
typedef InspectorChanges = Map<InspectorField, Object?>;

/// Applies [changes] to [features] as one undo entry. The fields must have
/// been built from those features.
void applyInspectorChanges(
  EditorContext editor,
  List<Feature> features,
  InspectorChanges changes,
) => editor.history.run('Inspector Update', (transaction) {
  transaction.watch(features);
  changes.forEach((field, value) => field.apply(value));
});
