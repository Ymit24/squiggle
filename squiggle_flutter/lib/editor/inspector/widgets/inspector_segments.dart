import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// A few options side by side in equal segments, to pick from or to act with.
class InspectorSegments<T> extends StatelessWidget {
  const InspectorSegments({
    super.key,
    required this.options,
    required this.active,
    required this.tooltipFor,
    required this.onSelected,
    required this.builder,
  }) : _isAction = false;

  /// Runs an action per press, with nothing to highlight in between.
  const InspectorSegments.actions({
    super.key,
    required this.options,
    required this.tooltipFor,
    required this.onSelected,
    required this.builder,
  }) : active = null,
       _isAction = true;

  final List<T> options;

  /// The highlighted option, or null when the value is mixed or custom.
  final T? active;
  final String Function(T option) tooltipFor;
  final ValueChanged<T> onSelected;
  final Widget Function(T option, Color color) builder;
  final bool _isAction;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.base,
        borderRadius: BorderRadius.circular(theme.radii.button),
      ),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: InspectorOption(
                tooltip: tooltipFor(option),
                isActive: active == option,
                selectable: !_isAction,
                onPressed: () => onSelected(option),
                builder: (color) => builder(option, color),
              ),
            ),
        ],
      ),
    );
  }
}
