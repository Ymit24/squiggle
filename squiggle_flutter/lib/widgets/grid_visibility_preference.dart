import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/theme/theme.dart';
import 'package:squiggle_flutter/utils/grid.dart';
import 'package:squiggle_flutter/widgets/preference_builder.dart';

/// Selects the world-space grid style drawn behind the editor canvas.
class GridVisibilityPreference extends StatelessWidget {
  const GridVisibilityPreference({super.key});

  static const preferenceKey = 'grid-lines-visible';
  static const options = [
    (style: GridStyle.off, label: 'Off'),
    (style: GridStyle.dots, label: 'Dots'),
    (style: GridStyle.lines, label: 'Lines'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final spacing = theme.spacing;
    final colors = theme.colors;
    final database = context.read<AppDatabase>();

    return PreferenceBuilder(
      preferenceKey: preferenceKey,
      initialValue: GridStyle.lines.name,
      builder: (context, value) {
        final selected = GridStyle.fromPreference(value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radii.button),
            border: Border.all(color: colors.surface1),
          ),
          child: Padding(
            padding: EdgeInsets.all(spacing.menuPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: spacing.menuPadding,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.grid_view_rounded,
                      size: spacing.toolbarIconSize,
                      color: colors.subtext0,
                    ),
                    SizedBox(width: spacing.menuPadding),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Grid',
                            style: theme.typography.menuItemLabel.copyWith(
                              color: colors.text,
                            ),
                          ),
                          Text(
                            'Guide style behind the canvas',
                            style: theme.typography.menuItemLabel.copyWith(
                              color: colors.subtext0,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<GridStyle>(
                    segments: [
                      for (final option in options)
                        ButtonSegment(
                          value: option.style,
                          label: Text(option.label),
                        ),
                    ],
                    selected: {selected},
                    showSelectedIcon: false,
                    style: _style(theme),
                    onSelectionChanged: (selection) => database.preferencesDao
                        .setValue(preferenceKey, selection.first.name),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  ButtonStyle _style(SquiggleTheme theme) {
    final colors = theme.colors;
    return ButtonStyle(
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: WidgetStatePropertyAll(Size(0, theme.spacing.buttonHeight)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: theme.spacing.menuPadding),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: WidgetStatePropertyAll(
        theme.typography.menuItemLabel.copyWith(fontSize: 12),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.radii.button),
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? colors.surface0 : colors.base,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? colors.text : colors.subtext0,
      ),
      side: WidgetStatePropertyAll(BorderSide(color: colors.surface1)),
    );
  }
}
