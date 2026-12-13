import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// The entered group and the groups around it, outermost first. Each crumb
/// selects its group from the level above it.
class GroupBreadcrumb extends StatelessWidget {
  const GroupBreadcrumb({
    super.key,
    required this.editorContext,
    required this.path,
  });

  final EditorContext editorContext;
  final List<Group> path;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final separator = Text('›', style: TextStyle(color: theme.colors.subtext0));
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: theme.spacing.swatchGap,
      children: [
        for (final (index, group) in path.indexed) ...[
          if (index > 0) separator,
          InkWell(
            borderRadius: BorderRadius.circular(theme.radii.input),
            onTap: () => editorContext.selection
              ..enterGroup(group.groupId)
              ..setSelection([group.id]),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                group.displayName,
                style: theme.typography.actionButtonLabel.copyWith(
                  color: index == path.length - 1
                      ? theme.colors.text
                      : theme.colors.subtext0,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
