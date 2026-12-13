import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/auto_layout_commands.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/alignment_swatch.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_shell.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_stepper.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Auto layout controls for one selected [group]: add or remove it, then its
/// direction, alignment, gap and grid columns.
class AutoLayoutInspectorFields extends StatelessWidget {
  const AutoLayoutInspectorFields({
    super.key,
    required this.editorContext,
    required this.group,
  });

  final EditorContext editorContext;
  final Group group;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final layout = group.layout;
    final header = _header(theme, layout);
    if (layout == null) return header;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: theme.spacing.panelSectionSpacing,
      children: [
        header,
        InspectorFieldShell(
          label: 'Align',
          child: _choices(
            theme,
            values: StackAlign.values,
            selected: layout.align,
            icon: (align) => _alignIcon(layout.direction, align),
            tooltip: (align) => 'Align ${align.name}',
            onSelected: (align) => _set(layout.copyWith(align: align)),
          ),
        ),
        InspectorFieldShell(
          label: 'Gap',
          child: InspectorStepper(
            label: 'gap',
            value: layout.gap.round(),
            step: 4,
            onChanged: (gap) => _set(layout.copyWith(gap: gap.toDouble())),
          ),
        ),
        if (layout.direction == StackDirection.grid)
          InspectorFieldShell(
            label: 'Columns',
            child: InspectorStepper(
              label: 'columns',
              value: layout.columns,
              min: 1,
              onChanged: (columns) => _set(layout.copyWith(columns: columns)),
            ),
          ),
      ],
    );
  }

  /// The section title with its add or remove button and, once added, the
  /// direction choices.
  Widget _header(SquiggleTheme theme, StackLayout? layout) =>
      InspectorFieldShell(
        label: 'Auto layout',
        trailing: AlignmentSwatch(
          icon: layout == null ? Icons.add : Icons.remove,
          tooltip: layout == null ? 'Add auto layout' : 'Remove auto layout',
          isActive: false,
          enabled: true,
          onPressed: layout == null
              ? () => addAutoLayout(editorContext)
              : () => _set(null),
        ),
        child: layout == null
            ? const SizedBox.shrink()
            : _choices(
                theme,
                values: StackDirection.values,
                selected: layout.direction,
                icon: (direction) => switch (direction) {
                  StackDirection.row => Icons.view_column_outlined,
                  StackDirection.column => Icons.view_agenda_outlined,
                  StackDirection.grid => Icons.grid_view,
                },
                tooltip: (direction) => switch (direction) {
                  StackDirection.row => 'Row',
                  StackDirection.column => 'Column',
                  StackDirection.grid => 'Grid',
                },
                onSelected: (direction) =>
                    _set(layout.copyWith(direction: direction)),
              ),
      );

  void _set(StackLayout? layout) =>
      setStackLayout(editorContext, group, layout);

  /// One swatch per value, the [selected] one active.
  static Widget _choices<T>(
    SquiggleTheme theme, {
    required List<T> values,
    required T selected,
    required IconData Function(T value) icon,
    required String Function(T value) tooltip,
    required ValueChanged<T> onSelected,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: theme.spacing.swatchGap,
    children: [
      for (final value in values)
        AlignmentSwatch(
          icon: icon(value),
          tooltip: tooltip(value),
          isActive: value == selected,
          enabled: true,
          onPressed: () => onSelected(value),
        ),
    ],
  );

  /// Columns align across, rows and grid cells align down.
  static IconData _alignIcon(StackDirection direction, StackAlign align) =>
      direction == StackDirection.column
      ? switch (align) {
          StackAlign.start => Icons.align_horizontal_left,
          StackAlign.center => Icons.align_horizontal_center,
          StackAlign.end => Icons.align_horizontal_right,
        }
      : switch (align) {
          StackAlign.start => Icons.align_vertical_top,
          StackAlign.center => Icons.align_vertical_center,
          StackAlign.end => Icons.align_vertical_bottom,
        };
}
