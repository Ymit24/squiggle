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

/// Width of one icon in a row of actions.
const contextBarActionWidth = 28.0;

/// The second row of the context bar: the controls of one [tab].
class ContextBarControls extends StatelessWidget {
  const ContextBarControls({
    super.key,
    required this.editorContext,
    required this.tab,
    required this.fields,
  });

  static const _segmentsWidth = 94.0;

  final EditorContext editorContext;
  final ContextBarTab tab;
  final List<InspectorField> fields;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: inspectorControlHeight,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: tab == ContextBarTab.arrange
          ? _arrangeActions()
          : [for (final field in fields) _buildField(context, field)],
    ),
  );

  Widget _buildField(BuildContext context, InspectorField field) {
    if (field is InspectorColorField) {
      return field.buildPalette(
        context,
        (color) => _apply(field, color),
        singleLine: true,
      );
    }
    return SizedBox(
      width: _segmentsWidth,
      child: field.build(context, (dynamic value) => _apply(field, value)),
    );
  }

  List<Widget> _arrangeActions() => [
    SizedBox(
      width: 6 * contextBarActionWidth,
      child: NodeAlignSelector(
        onAlign: (alignment) => alignSelection(editorContext, alignment),
      ),
    ),
    if (canDistributeSelection(editorContext))
      SizedBox(
        width: 2 * contextBarActionWidth,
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
