import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/brush_field_reset_button.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/divided_column.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_control.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_titled_group.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_position_selector.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

/// New values keyed by the field they belong to.
typedef InspectorChanges = Map<InspectorField, Object?>;

/// [fields] under one name per [InspectorGroup], every option in view.
class InspectorFieldGroups extends StatelessWidget {
  const InspectorFieldGroups({
    super.key,
    required this.fields,
    required this.onChanged,
    this.overriddenKeys = const {},
    this.onReset,
  });

  final Iterable<InspectorField> fields;
  final ValueChanged<InspectorChanges> onChanged;

  /// Fields that [onReset] can clear; their group offers a reset button.
  final Set<String> overriddenKeys;
  final ValueChanged<Iterable<String>>? onReset;

  @override
  Widget build(BuildContext context) {
    final byGroup = groupBy(fields, (field) => field.group);
    return DividedColumn(
      children: [
        for (final group in InspectorGroup.values)
          if (byGroup[group] case final fields?)
            InspectorTitledGroup(
              label: group.label,
              action: _buildReset(fields),
              child: _buildControls(fields),
            ),
      ],
    );
  }

  Widget? _buildReset(List<InspectorField> fields) {
    final keys = fields
        .map((field) => field.fieldKey)
        .where(overriddenKeys.contains)
        .toList();
    if (keys.isEmpty) return null;
    return BrushFieldResetButton(onPressed: () => onReset?.call(keys));
  }

  /// Full-width controls get a row each; neighbouring half-width ones pair up.
  Widget _buildControls(List<InspectorField> fields) {
    final controls = _controls(fields);
    final rows = controls.splitBetween((a, b) => !(a.isHalf && b.isHalf));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: inspectorRowGap,
      children: [
        for (final run in rows)
          for (final pair in run.slices(2))
            // Controls side by side share the height of the taller one.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: inspectorColumnGap,
                children: [
                  for (final control in pair) Expanded(child: control.widget),
                ],
              ),
            ),
      ],
    );
  }

  List<({Widget widget, bool isHalf})> _controls(List<InspectorField> fields) {
    final vertical = fields
        .whereType<InspectorVerticalTextAlignmentField>()
        .firstOrNull;
    final horizontal = fields
        .whereType<InspectorHorizontalTextAlignmentField>()
        .firstOrNull;
    final hasPosition = vertical != null && horizontal != null;
    return [
      for (final field in fields)
        if (!hasPosition || (field != vertical && field != horizontal))
          (widget: _buildField(field), isHalf: _isHalfWidth(field)),
      if (hasPosition)
        (
          widget: TextPositionSelector(
            vertical: vertical.isMixed ? null : vertical.activeValue,
            horizontal: horizontal.isMixed ? null : horizontal.activeValue,
            onSelected: (v, h) => onChanged({vertical: v, horizontal: h}),
          ),
          isHalf: true,
        ),
    ];
  }

  /// Whether the control is narrow enough to share its row with another.
  bool _isHalfWidth(InspectorField field) => switch (field) {
    InspectorColorField() ||
    InspectorFillTypeField() ||
    InspectorFillOpacityField() => false,
    _ => true,
  };

  Widget _buildField(InspectorField field) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: field.label,
    child: InspectorFieldControl(
      field: field,
      onChanged: (value) => onChanged({field: value}),
    ),
  );
}
