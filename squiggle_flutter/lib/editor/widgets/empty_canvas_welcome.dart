import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

const _shortcuts = [
  ('R', 'Rectangle'),
  ('C', 'Ellipse'),
  ('L', 'Line'),
  ('T', 'Text'),
  ('H', 'Pan'),
];

/// Greets the user on a canvas that has never held content.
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
            child: Center(child: _content(context)),
          ),
        );
      },
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.squiggleTheme;
    final colors = theme.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.lineSquiggle, size: 56, color: colors.accent),
        const SizedBox(height: 16),
        Text(
          'Welcome to Squiggle',
          style: TextStyle(
            color: colors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Your canvas is empty. Pick a tool from the toolbar to start drawing.',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.subtext0, fontSize: 14),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (key, label) in _shortcuts)
              _shortcut(context, key, label),
          ],
        ),
      ],
    );
  }

  Widget _shortcut(BuildContext context, String key, String label) {
    final theme = context.squiggleTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 22),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: theme.decorations.tooltip(),
          child: Text(
            key,
            textAlign: TextAlign.center,
            style: theme.typography.hotkey.copyWith(
              color: theme.colors.text,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          label,
          style: theme.typography.menuItemLabel.copyWith(
            color: theme.colors.subtext0,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
