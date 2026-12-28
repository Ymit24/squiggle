import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_tooltip.dart';

/// A flat button that fills the space it is given: one option of a segmented
/// control, or a one-off action when [selectable] is false.
class InspectorOption extends StatefulWidget {
  const InspectorOption({
    super.key,
    required this.tooltip,
    this.isActive = false,
    this.selectable = true,
    required this.onPressed,
    required this.builder,
  });

  /// Name of the option, shown on hover and used as its accessible label.
  final String tooltip;
  final bool isActive;
  final bool selectable;
  final VoidCallback onPressed;

  /// Builds the content in the foreground color for the current state.
  final Widget Function(Color color) builder;

  @override
  State<InspectorOption> createState() => _InspectorOptionState();
}

class _InspectorOptionState extends State<InspectorOption> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final colors = theme.colors;
    return Semantics(
      button: true,
      selected: widget.selectable ? widget.isActive : null,
      label: widget.tooltip,
      child: SquiggleTooltip(
        label: widget.tooltip,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onPressed,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: inspectorMotion,
              constraints: const BoxConstraints(
                minHeight: inspectorControlHeight,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _background(theme),
                borderRadius: BorderRadius.circular(theme.radii.button),
              ),
              child: ExcludeSemantics(
                child: widget.builder(
                  widget.isActive || _hovering ? colors.text : colors.subtext0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _background(SquiggleTheme theme) {
    if (widget.isActive) return theme.colors.surface1;
    return theme.colors.surface0.withValues(alpha: _hovering ? 1 : 0);
  }
}
