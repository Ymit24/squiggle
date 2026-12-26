import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/models/text_alignment.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_tooltip.dart';

/// One of the nine spots in a [TextPositionSelector].
class TextPositionCell extends StatefulWidget {
  const TextPositionCell({
    super.key,
    required this.vertical,
    required this.horizontal,
    required this.isActive,
    required this.onPressed,
  });

  final TextVerticalAlignment vertical;
  final TextHorizontalAlignment horizontal;
  final bool isActive;
  final VoidCallback onPressed;

  /// For example "Top left", or "Center" for the middle spot.
  String get label => switch ((vertical, horizontal)) {
    (TextVerticalAlignment.center, TextHorizontalAlignment.center) => 'Center',
    (TextVerticalAlignment.center, final h) => 'Middle ${h.name}',
    (TextVerticalAlignment.top, final h) => 'Top ${h.name}',
    (TextVerticalAlignment.bottom, final h) => 'Bottom ${h.name}',
  };

  @override
  State<TextPositionCell> createState() => _TextPositionCellState();
}

class _TextPositionCellState extends State<TextPositionCell> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final isActive = widget.isActive;
    return Semantics(
      button: true,
      selected: isActive,
      label: 'Text ${widget.label.toLowerCase()}',
      child: SquiggleTooltip(
        label: widget.label,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onPressed,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: inspectorMotion,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _background(theme),
                borderRadius: BorderRadius.circular(2),
              ),
              child: AnimatedContainer(
                duration: inspectorMotion,
                width: isActive ? 9 : 3,
                height: isActive ? 7 : 3,
                decoration: BoxDecoration(
                  color: isActive ? theme.colors.text : theme.colors.subtext0,
                  borderRadius: BorderRadius.circular(1.5),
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
