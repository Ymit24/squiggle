import 'dart:async';

import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Opens its tab when pressed or when the pointer rests on it.
class ContextBarTabButton extends StatefulWidget {
  const ContextBarTabButton({
    super.key,
    required this.label,
    this.showLabel = true,
    required this.isOpen,
    required this.onOpen,
    required this.child,
  });

  /// Long enough that crossing a tab on the way down to the open tab's
  /// controls does not switch away from them, short enough to feel instant.
  static const hoverDelay = Duration(milliseconds: 90);

  final String label;
  final bool showLabel;
  final bool isOpen;
  final VoidCallback onOpen;

  /// Shows the current value beside the label.
  final Widget child;

  @override
  State<ContextBarTabButton> createState() => _ContextBarTabButtonState();
}

class _ContextBarTabButtonState extends State<ContextBarTabButton> {
  Timer? _hoverTimer;
  bool _hovering = false;

  @override
  void dispose() {
    _hoverTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final colors = theme.colors;
    final isLit = widget.isOpen || _hovering;
    return Semantics(
      button: true,
      selected: widget.isOpen,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onOpen,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        // Not on entering: panning can also slide the bar under the pointer.
        onHover: (_) => _hoverTimer ??= Timer(
          ContextBarTabButton.hoverDelay,
          widget.onOpen,
        ),
        onExit: (_) => _endHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onOpen,
          child: AnimatedContainer(
            duration: inspectorMotion,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: colors.surface0.withValues(alpha: widget.isOpen ? 1 : 0),
              borderRadius: BorderRadius.circular(theme.radii.button),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                widget.child,
                if (widget.showLabel)
                  Text(
                    widget.label,
                    style: theme.typography.groupLabel.copyWith(
                      color: isLit ? colors.text : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _endHover() {
    _hoverTimer?.cancel();
    _hoverTimer = null;
    setState(() => _hovering = false);
  }
}
