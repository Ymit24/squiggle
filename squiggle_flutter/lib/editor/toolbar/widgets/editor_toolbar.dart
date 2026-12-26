import 'package:flutter/material.dart' hide Divider;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/toolbar/tool_descriptor.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/toolbar/button.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/toolbar/divider.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Floating toolbar overlay, matching rust-version layout and styling.
class EditorToolbar extends StatelessWidget {
  const EditorToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final editor = context.read<EditorContext>();
    final theme = context.squiggleTheme;
    final spacing = theme.spacing;

    return Positioned(
      top: spacing.overlayTop,
      left: 0,
      right: 0,
      child: Center(
        child: ListenableBuilder(
          listenable: Listenable.merge([editor.tool, editor.history]),
          builder: (context, _) {
            final activeTool = editor.tool.activeTool;
            return DecoratedBox(
              decoration: theme.decorations.floatingPanel(),
              child: Padding(
                padding: EdgeInsets.all(spacing.toolbarPadding),
                child: SizedBox(
                  height: spacing.toolbarButtonSize,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: spacing.toolbarGap,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Button(
                        icon: editor.tool.isLocked
                            ? LucideIcons.lock
                            : LucideIcons.lockOpen,
                        hotkey: 'Q',
                        tooltip: editor.tool.isLocked
                            ? 'Unlock tool'
                            : 'Lock tool',
                        shortcuts: const ['Q'],
                        isToggle: true,
                        isActive: editor.tool.isLocked,
                        onPressed: editor.tool.toggleLock,
                      ),
                      const Divider(),
                      for (final tool in toolDescriptors)
                        Button(
                          icon: tool.icon,
                          iconAsset: tool.iconAsset,
                          label: tool.glyph,
                          hotkey: tool.keyLabels.last,
                          tooltip: tool.name,
                          shortcuts: tool.keyLabels,
                          isActive: tool.matches(activeTool),
                          onPressed: () => editor.setTool(tool.create()),
                        ),
                      const Divider(),
                      Button(
                        icon: Icons.undo,
                        tooltip: 'Undo',
                        shortcuts: const ['⌘Z'],
                        isActive: false,
                        onPressed: editor.history.canUndo ? editor.undo : null,
                      ),
                      Button(
                        icon: Icons.redo,
                        tooltip: 'Redo',
                        shortcuts: const ['⇧⌘Z'],
                        isActive: false,
                        onPressed: editor.history.canRedo ? editor.redo : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
