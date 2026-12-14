import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

/// Points a fresh, empty canvas at the toolbar with a first thing to try.
///
/// Fades away while a creation tool is active and stays hidden once the
/// document gains its first node, even if that content is later removed.
class EmptyCanvasWelcome extends StatefulWidget {
  const EmptyCanvasWelcome({super.key, required this.editorContext});

  final EditorContext editorContext;

  @override
  State<EmptyCanvasWelcome> createState() => _EmptyCanvasWelcomeState();
}

class _EmptyCanvasWelcomeState extends State<EmptyCanvasWelcome> {
  bool _hadContent = false;

  @override
  Widget build(BuildContext context) {
    final editor = widget.editorContext;
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        _hadContent |= editor.document.nodes.isNotEmpty;
        if (_hadContent) return const SizedBox.shrink();

        return IgnorePointer(
          child: AnimatedOpacity(
            opacity: editor.tool.activeTool is SelectTool ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: _content(context),
          ),
        );
      },
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.squiggleTheme;
    final spacing = theme.spacing;
    final toolbarBottom =
        spacing.overlayTop +
        spacing.toolbarButtonSize +
        spacing.toolbarPadding * 2;

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(top: toolbarBottom + 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(56, 64),
              painter: _ArrowPainter(theme.colors.accent),
            ),
            const SizedBox(height: 4),
            Text(
              'pick a tool',
              style: TextStyle(color: theme.colors.accent, fontSize: 17),
            ),
            const SizedBox(height: 20),
            _pressHint(context),
          ],
        ),
      ),
    );
  }

  Widget _pressHint(BuildContext context) {
    final theme = context.squiggleTheme;
    final style = TextStyle(color: theme.colors.subtext0, fontSize: 14);

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Text('or press', style: style),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: theme.decorations.tooltip(),
          child: Text(
            'R',
            style: theme.typography.hotkey.copyWith(
              color: theme.colors.text,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text('and drag', style: style),
      ],
    );
  }
}

/// A loose curved arrow sweeping up and to the right.
class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final tail = Offset(size.width * 0.3, size.height);
    final control1 = Offset(0, size.height * 0.6);
    final control2 = Offset(size.width * 0.1, size.height * 0.15);
    final tip = Offset(size.width * 0.8, 2);
    canvas.drawPath(
      Path()
        ..moveTo(tail.dx, tail.dy)
        ..cubicTo(
          control1.dx,
          control1.dy,
          control2.dx,
          control2.dy,
          tip.dx,
          tip.dy,
        ),
      paint,
    );

    final angle = (tip - control2).direction;
    const headLength = 10.0;
    canvas.drawPath(
      Path()
        ..moveTo(
          tip.dx - headLength * math.cos(angle - 0.5),
          tip.dy - headLength * math.sin(angle - 0.5),
        )
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(
          tip.dx - headLength * math.cos(angle + 0.5),
          tip.dy - headLength * math.sin(angle + 0.5),
        ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.color != color;
}
