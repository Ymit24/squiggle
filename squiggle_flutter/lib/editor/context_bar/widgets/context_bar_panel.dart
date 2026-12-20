import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_controls.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_tabs.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/editor/layout_commands.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// A row of tabs over the open tab's controls.
///
/// Every tab's controls are laid out at once and only the open ones shown, so
/// the bar is always as large as its largest tab and never resizes or moves
/// under the pointer when the tab changes.
class ContextBarPanel extends StatelessWidget {
  const ContextBarPanel({
    super.key,
    required this.editorContext,
    required this.tab,
  });

  final EditorContext editorContext;
  final ValueNotifier<ContextBarTab> tab;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      editorContext.selection,
      editorContext.history,
      tab,
    ]),
    builder: (context, _) {
      final features = ResolvedSelection.of(editorContext).features;
      final fields = InspectorField.byKeyForFeatures(features);
      final tabs = ContextBarTab.available(
        fields,
        canArrange: canAlignSelection(editorContext),
      );
      if (tabs.isEmpty) return const SizedBox.shrink();
      final open = tabs.contains(tab.value) ? tab.value : tabs.first;
      final theme = context.squiggleTheme;

      return Container(
        decoration: theme.decorations.floatingPanel(),
        padding: const EdgeInsets.all(5),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ContextBarTabs(
                editorContext: editorContext,
                tabs: tabs,
                open: open,
                fields: fields,
                onOpen: (value) => tab.value = value,
              ),
              Divider(height: 11, thickness: 1, color: theme.colors.surface0),
              Padding(
                padding: const EdgeInsets.fromLTRB(5, 3, 5, 4),
                child: Stack(
                  children: [
                    for (final tab in tabs)
                      _buildControls(tab, fields, isOpen: tab == open),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _buildControls(
    ContextBarTab tab,
    Map<String, InspectorField> fields, {
    required bool isOpen,
  }) => IgnorePointer(
    key: ValueKey(tab),
    ignoring: !isOpen,
    child: ExcludeSemantics(
      excluding: !isOpen,
      child: AnimatedOpacity(
        opacity: isOpen ? 1 : 0,
        duration: inspectorMotion,
        child: ContextBarControls(
          editorContext: editorContext,
          tab: tab,
          fields: tab.fieldsIn(fields),
        ),
      ),
    ),
  );
}
