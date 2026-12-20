import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_tab_button.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_tab_preview.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/node_align_selector.dart';
import 'package:squiggle_flutter/editor/layout_commands.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/models/node_layout.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// The first row of the context bar: the tabs, with the most used alignments
/// in reach beside the tab that holds them all.
class ContextBarTabs extends StatelessWidget {
  const ContextBarTabs({
    super.key,
    required this.editorContext,
    required this.tabs,
    required this.open,
    required this.fields,
    required this.onOpen,
  });

  static const _quickAlignments = [
    NodeAlignment.left,
    NodeAlignment.centerHorizontal,
    NodeAlignment.right,
  ];

  final EditorContext editorContext;
  final List<ContextBarTab> tabs;
  final ContextBarTab open;
  final Map<String, InspectorField> fields;
  final ValueChanged<ContextBarTab> onOpen;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 2,
    children: [
      for (final tab in tabs) ...[
        if (tab == ContextBarTab.arrange) ..._buildQuickAlignments(context),
        if (tab == ContextBarTab.arrange)
          _buildTab(tab)
        else
          Expanded(child: _buildTab(tab)),
      ],
    ],
  );

  Widget _buildTab(ContextBarTab tab) => ContextBarTabButton(
    key: ValueKey(tab),
    label: tab.labelFor(fields),
    showLabel: tab != ContextBarTab.arrange,
    isOpen: tab == open,
    onOpen: () => onOpen(tab),
    child: ContextBarTabPreview(tab: tab, fields: fields),
  );

  List<Widget> _buildQuickAlignments(BuildContext context) => [
    Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: context.squiggleTheme.colors.surface1,
    ),
    SizedBox(
      width: _quickAlignments.length * 28,
      child: NodeAlignSelector(
        alignments: _quickAlignments,
        onAlign: (alignment) => alignSelection(editorContext, alignment),
      ),
    ),
  ];
}
