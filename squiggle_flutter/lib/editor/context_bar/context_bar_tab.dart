import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

/// The groups of settings in the context bar, in display order.
///
/// The bar offers the fields named here when the selection has them. Nothing
/// else edits a selection, so every field needs an entry.
enum ContextBarTab {
  stroke('Stroke', ['strokeColor']),
  fill('Fill', ['fillColor', 'fillType', 'fillOpacity']),
  line('Line', ['strokeType', 'strokeWidth']),
  ends('Ends', ['startEndCap', 'endEndCap']),
  text('Text', ['fontSize', 'verticalAlignment', 'horizontalAlignment']),
  arrange('Arrange', []);

  const ContextBarTab(this._label, this.fieldKeys);

  final String _label;
  final List<String> fieldKeys;

  /// The tab's name; text has a plain color rather than a stroke.
  String labelFor(Map<String, InspectorField> fields) =>
      this == stroke && fields['strokeColor']?.group == InspectorGroup.text
      ? 'Color'
      : _label;

  /// This tab's fields among [fields], in display order.
  List<InspectorField> fieldsIn(Map<String, InspectorField> fields) => [
    for (final key in fieldKeys) ?fields[key],
  ];

  static List<ContextBarTab> available(
    Map<String, InspectorField> fields, {
    required bool canArrange,
  }) => [
    for (final tab in values)
      if (tab == arrange ? canArrange : tab.fieldsIn(fields).isNotEmpty) tab,
  ];
}
