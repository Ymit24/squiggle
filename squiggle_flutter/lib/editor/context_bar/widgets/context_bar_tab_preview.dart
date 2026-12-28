import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_control.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/line_end_cap_selector.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/stroke_type_preview.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// The current value behind a tab, drawn small enough to sit in the tab.
class ContextBarTabPreview extends StatelessWidget {
  const ContextBarTabPreview({
    super.key,
    required this.tab,
    required this.fields,
  });

  final ContextBarTab tab;
  final Map<String, InspectorField> fields;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final color = theme.colors.text;
    return switch (tab) {
      ContextBarTab.stroke => _buildColor(
        context,
        (shown) => BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: shown, width: 3),
        ),
      ),
      ContextBarTab.fill => _buildColor(
        context,
        (shown) => BoxDecoration(
          color: shown,
          borderRadius: BorderRadius.circular(theme.radii.swatch),
          border: Border.all(color: theme.colors.text.withValues(alpha: 0.3)),
        ),
      ),
      ContextBarTab.line => StrokeTypePreview(
        type: _valueOf<StrokeType>('strokeType') ?? StrokeType.solid,
        color: color,
      ),
      ContextBarTab.ends => Icon(
        lineEndCapIcon(
          _valueOf<LineEndCap>('endEndCap') ?? LineEndCap.rounded,
          isStart: false,
        ),
        size: 16,
        color: color,
      ),
      ContextBarTab.text => Text(
        'Aa',
        style: theme.typography.groupLabel.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      ContextBarTab.arrange => Icon(
        Icons.more_horiz,
        size: 16,
        color: theme.colors.subtext0,
      ),
    };
  }

  /// A neutral chip stands in for mixed colors and for none.
  Widget _buildColor(
    BuildContext context,
    BoxDecoration Function(Color shown) decorationFor,
  ) {
    final field = tab.fieldsIn(fields).whereType<InspectorColorField>().first;
    final shown = shownInspectorColor(field, Theme.of(context).brightness);
    return Container(
      width: 13,
      height: 13,
      decoration: decorationFor(
        shown == null || shown.a == 0
            ? context.squiggleTheme.colors.surface1
            : shown.withValues(alpha: 1),
      ),
    );
  }

  /// The value of field [key], unless it is missing or mixed.
  T? _valueOf<T>(String key) {
    final field = fields[key];
    if (field == null || field.isMixed) return null;
    return field.activeValue as T;
  }
}
