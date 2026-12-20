import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_commands.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_align_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_distribute_selector.dart';
import 'package:squiggle_flutter/editor/layout_commands.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

/// The second row of the context bar: the controls of one [tab], sharing its
/// whole width.
class ContextBarControls extends StatelessWidget {
  const ContextBarControls({
    super.key,
    required this.editorContext,
    required this.tab,
    required this.fields,
  });

  static const _minSegmentsWidth = 84.0;

  final EditorContext editorContext;
  final ContextBarTab tab;
  final List<InspectorField> fields;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: inspectorControlHeight,
    child: Row(
      spacing: 8,
      children: tab == ContextBarTab.arrange
          ? _arrangeActions()
          : [for (final field in fields) _buildField(context, field)],
    ),
  );

  Widget _buildField(BuildContext context, InspectorField field) {
    if (field is InspectorColorField) {
      final palette = field.buildPalette(
        context,
        (color) => _apply(field, color),
        singleLine: true,
      );
      // Beside another control the swatches stay close together.
      return fields.length == 1 ? Expanded(child: palette) : palette;
    }
    return Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: _minSegmentsWidth),
        child: field.build(context, (dynamic value) => _apply(field, value)),
      ),
    );
  }

  List<Widget> _arrangeActions() => [
    Expanded(
      flex: 3,
      child: NodeAlignSelector(
        onAlign: (alignment) => alignSelection(editorContext, alignment),
      ),
    ),
    if (canDistributeSelection(editorContext))
      Expanded(
        child: NodeDistributeSelector(
          onDistribute: (distribution) =>
              distributeSelection(editorContext, distribution),
        ),
      ),
  ];

  void _apply(InspectorField field, Object? value) => applyInspectorChanges(
    editorContext,
    ResolvedSelection.of(editorContext).features,
    {field: value},
  );
}
