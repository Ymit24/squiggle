import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/layer_order_commands.dart';
import 'package:squiggle_flutter/editor/toolbar/intents.dart';
import 'package:squiggle_flutter/editor/toolbar/tool_descriptor.dart';
import 'package:squiggle_flutter/editor/toolbar/widgets/shortcuts/shortcuts_scope.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/services/clipboard.dart';
import 'package:squiggle_flutter/services/duplicate_nodes.dart';
import 'package:squiggle_flutter/tools/drawing_tool.dart';
import 'package:squiggle_flutter/widgets/preferences_panel.dart';

const _brushKeys = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

final _toolShortcuts = <ShortcutActivator, Intent>{
  for (final tool in toolDescriptors)
    for (final key in tool.keys) SingleActivator(key): ActivateToolIntent(tool),
  for (final (index, key) in _brushKeys.indexed)
    SingleActivator(key, meta: true): ActivateBrushIntent(index),
  for (final (index, key) in _brushKeys.indexed)
    SingleActivator(key, control: true): ActivateBrushIntent(index),
  SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true):
      ReorderSelectedNodesIntent(LayerOrder.backward),
  SingleActivator(LogicalKeyboardKey.bracketLeft, control: true):
      ReorderSelectedNodesIntent(LayerOrder.backward),
  SingleActivator(LogicalKeyboardKey.bracketRight, meta: true):
      ReorderSelectedNodesIntent(LayerOrder.forward),
  SingleActivator(LogicalKeyboardKey.bracketRight, control: true):
      ReorderSelectedNodesIntent(LayerOrder.forward),
  SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true, alt: true):
      ReorderSelectedNodesIntent(LayerOrder.back),
  SingleActivator(LogicalKeyboardKey.bracketLeft, control: true, alt: true):
      ReorderSelectedNodesIntent(LayerOrder.back),
  SingleActivator(LogicalKeyboardKey.bracketRight, meta: true, alt: true):
      ReorderSelectedNodesIntent(LayerOrder.front),
  SingleActivator(LogicalKeyboardKey.bracketRight, control: true, alt: true):
      ReorderSelectedNodesIntent(LayerOrder.front),
  SingleActivator(LogicalKeyboardKey.keyD, meta: true):
      DuplicateSelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.keyD, control: true):
      DuplicateSelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.keyQ): ToggleToolLockIntent(),
  SingleActivator(LogicalKeyboardKey.backspace): DeleteSelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.delete): DeleteSelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.escape): ClearSelectionIntent(),
  SingleActivator(LogicalKeyboardKey.keyA, meta: true): SelectAllIntent(),
  SingleActivator(LogicalKeyboardKey.keyA, control: true): SelectAllIntent(),
  SingleActivator(LogicalKeyboardKey.keyC, meta: true):
      CopySelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.keyC, control: true):
      CopySelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.keyX, meta: true):
      CutSelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.keyX, control: true):
      CutSelectedFeaturesIntent(),
  SingleActivator(LogicalKeyboardKey.keyZ, meta: true): UndoDocumentIntent(),
  SingleActivator(LogicalKeyboardKey.keyZ, control: true): UndoDocumentIntent(),
  SingleActivator(LogicalKeyboardKey.keyZ, meta: true, shift: true):
      RedoDocumentIntent(),
  SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true):
      RedoDocumentIntent(),
  SingleActivator(LogicalKeyboardKey.keyY, meta: true): RedoDocumentIntent(),
  SingleActivator(LogicalKeyboardKey.keyY, control: true): RedoDocumentIntent(),
  SingleActivator(LogicalKeyboardKey.keyV, meta: true): PasteImageIntent(),
  SingleActivator(LogicalKeyboardKey.keyV, control: true): PasteImageIntent(),
  SingleActivator(LogicalKeyboardKey.comma, meta: true):
      OpenPreferencesIntent(),
  SingleActivator(LogicalKeyboardKey.comma, control: true):
      OpenPreferencesIntent(),
};

/// Keyboard shortcuts for tool activation.
///
/// Holds keyboard focus at this level so R/C/V work whether the user last
/// interacted with the toolbar or the canvas.
class ToolShortcuts extends StatefulWidget {
  const ToolShortcuts({
    required this.child,
    this.textEditOpen = false,
    super.key,
  });

  final Widget child;
  final bool textEditOpen;

  @override
  State<ToolShortcuts> createState() => _ToolShortcutsState();
}

class _ToolShortcutsState extends State<ToolShortcuts> {
  final FocusNode _focusNode = FocusNode();
  final _shortcuts = _CanvasShortcutManager();

  @override
  void didUpdateWidget(ToolShortcuts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.textEditOpen && !widget.textEditOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _shortcuts.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textEditOpen = widget.textEditOpen;
    return ShortcutsScope(
      focusNode: _focusNode,
      child: Shortcuts.manager(
        manager: _shortcuts
          ..shortcuts = textEditOpen ? const {} : _toolShortcuts,
        child: Actions(
          actions: {
            ActivateToolIntent: _action<ActivateToolIntent>(
              (editor, intent) => editor.setTool(intent.tool.create()),
            ),
            ToggleToolLockIntent: _action<ToggleToolLockIntent>(
              (editor, _) => editor.tool.toggleLock(),
            ),
            ActivateBrushIntent: _action<ActivateBrushIntent>(
              (editor, intent) => _activateBrush(editor, intent.index),
            ),
            ClearSelectionIntent: _action<ClearSelectionIntent>(
              (editor, _) => editor.escapeSelection(),
            ),
            SelectAllIntent: _action<SelectAllIntent>(
              (editor, _) => editor.selectAll(),
            ),
            ReorderSelectedNodesIntent: _action<ReorderSelectedNodesIntent>(
              (editor, intent) => reorderSelectedNodes(editor, intent.action),
            ),
            CopySelectedFeaturesIntent: _action<CopySelectedFeaturesIntent>(
              (editor, _) => copySelectedNodesToClipboard(
                context: editor,
                imageRepository: context.read<ImageRepository>(),
              ),
            ),
            CutSelectedFeaturesIntent: _action<CutSelectedFeaturesIntent>(
              (editor, _) => cutSelectedNodesToClipboard(
                context: editor,
                imageRepository: context.read<ImageRepository>(),
              ),
            ),
            PasteImageIntent: _action<PasteImageIntent>(
              (editor, _) => pasteFromClipboard(
                context: editor,
                imageRepository: context.read<ImageRepository>(),
              ),
            ),
            DuplicateSelectedFeaturesIntent:
                _action<DuplicateSelectedFeaturesIntent>(
                  (editor, _) => duplicateSelectedNodes(editor),
                ),
            UndoDocumentIntent: _action<UndoDocumentIntent>(
              (editor, _) => editor.undo(),
            ),
            RedoDocumentIntent: _action<RedoDocumentIntent>(
              (editor, _) => editor.redo(),
            ),
            OpenPreferencesIntent: _action<OpenPreferencesIntent>(
              (editor, _) => showPreferences(context),
            ),
          },
          child: Focus(
            focusNode: _focusNode,
            autofocus: !textEditOpen,
            onKeyEvent: (node, event) {
              if (widget.textEditOpen || _isTyping) {
                return KeyEventResult.ignored;
              }
              if (event is! KeyDownEvent) return KeyEventResult.ignored;
              final editor = context.read<EditorContext>();
              return editor.tool.onKeyEvent(editor, event)
                  ? KeyEventResult.handled
                  : KeyEventResult.ignored;
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }

  /// An action that does nothing while text is edited, when these keys belong
  /// to the text.
  Action<T> _action<T extends Intent>(
    void Function(EditorContext editor, T intent) run,
  ) => CallbackAction<T>(
    onInvoke: (intent) {
      if (!widget.textEditOpen) run(context.read<EditorContext>(), intent);
      return null;
    },
  );

  void _activateBrush(EditorContext editor, int index) {
    final profiles = editor.brushes.profiles;
    if (editor.selection.isEmpty &&
        editor.tool.activeTool is DrawingTool &&
        index < profiles.length) {
      editor.brushes.activate(profiles[index].id);
    }
  }
}

class OpenPreferencesIntent extends Intent {
  const OpenPreferencesIntent();
}

/// Whether a text field has focus: its keys must never switch tools or edit
/// the selection.
bool get _isTyping =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>() !=
    null;

class _CanvasShortcutManager extends ShortcutManager {
  @override
  KeyEventResult handleKeypress(BuildContext context, KeyEvent event) =>
      _isTyping ? KeyEventResult.ignored : super.handleKeypress(context, event);
}
