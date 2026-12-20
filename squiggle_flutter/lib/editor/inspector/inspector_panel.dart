import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_section.dart';
import 'package:squiggle_flutter/editor/inspector/inspector_sections.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/divided_column.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

class InspectorPanel extends StatelessWidget {
  const InspectorPanel({
    super.key,
    required this.editorContext,
    this.sections = defaultInspectorSections,
  });

  final EditorContext editorContext;
  final List<InspectorSection> sections;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([
        editorContext.selection,
        editorContext.history,
        editorContext.tool,
        editorContext.brushes,
      ]),
      builder: (context, _) {
        final selection = ResolvedSelection.of(editorContext);
        final shown = [
          for (final section in sections)
            if (section.appliesTo(editorContext, selection)) section,
        ];
        if (shown.isEmpty) return const SizedBox.shrink();

        return SizedBox(
          width: inspectorWidth,
          child: DecoratedBox(
            decoration: theme.decorations.floatingPanel(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.floatingPanel),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: theme.spacing.panelPadding,
                  vertical: 4,
                ),
                child: DividedColumn(
                  children: [
                    for (final section in shown)
                      section.build(context, editorContext, selection),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
