import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/brush_dropdown.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/brush_name_dialog.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/delete_brush_dialog.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_menu_item.dart';

class BrushPicker extends StatefulWidget {
  const BrushPicker({
    super.key,
    required this.editorContext,
    required this.imageRepository,
  });
  final EditorContext editorContext;
  final ImageRepository imageRepository;

  @override
  State<BrushPicker> createState() => _BrushPickerState();
}

class _BrushPickerState extends State<BrushPicker> {
  final _picker = MenuController();
  final _actions = MenuController();

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    final editor = widget.editorContext;
    final brush = editor.brushes.active;
    const width = inspectorWidth;
    final buttonStyle = theme.menuItemStyle().copyWith(
      minimumSize: const WidgetStatePropertyAll(
        Size(0, inspectorControlHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 6),
      ),
      side: WidgetStatePropertyAll(BorderSide(color: theme.colors.surface1)),
    );
    return Row(
      children: [
        Expanded(
          child: MenuAnchor(
            controller: _picker,
            consumeOutsideTap: false,
            // Line the menu up with the panel's left edge.
            alignmentOffset: Offset(
              -theme.spacing.panelPadding -
                  inspectorLabelWidth -
                  theme.spacing.panelLabelSpacing,
              4,
            ),
            style: theme.menuStyle().copyWith(
              fixedSize: const WidgetStatePropertyAll(Size.fromWidth(width)),
            ),
            menuChildren: [
              Focus(
                autofocus: true,
                child: BrushDropdown(
                  brushes: editor.brushes,
                  imageRepository: widget.imageRepository,
                  onCreate: _create,
                ),
              ),
            ],
            builder: (context, controller, _) => TextButton(
              key: const ValueKey('brush-picker-trigger'),
              style: buttonStyle,
              onPressed: () {
                _actions.close();
                controller.isOpen ? controller.close() : controller.open();
              },
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      brush.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.expand_more, size: 16),
                ],
              ),
            ),
          ),
        ),
        if (!brush.isScratch) ...[
          const SizedBox(width: 4),
          MenuAnchor(
            controller: _actions,
            consumeOutsideTap: false,
            style: theme.menuStyle(),
            menuChildren: [
              Focus(
                autofocus: true,
                child: SquiggleMenuItem(
                  label: 'Rename…',
                  icon: Icons.edit_outlined,
                  onPressed: _rename,
                ),
              ),
              SquiggleMenuItem(
                label: 'Delete brush',
                icon: Icons.delete_outline,
                danger: true,
                onPressed: _delete,
              ),
            ],
            builder: (context, controller, _) => Tooltip(
              message: 'Manage active brush',
              child: SizedBox(
                width: 28,
                child: TextButton(
                  key: const ValueKey('brush-actions-trigger'),
                  style: buttonStyle,
                  onPressed: () {
                    _picker.close();
                    controller.isOpen ? controller.close() : controller.open();
                  },
                  child: const Icon(Icons.more_horiz, size: 18),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _create() =>
      showCreateBrushDialog(context, widget.editorContext.brushes);

  Future<void> _rename() async {
    final editor = widget.editorContext;
    final brush = editor.brushes.active;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => BrushNameDialog(creating: false, initialName: brush.name),
    );
    if (!mounted || name == null) return;
    editor.brushes.rename(brush.id, name);
  }

  Future<void> _delete() async {
    final editor = widget.editorContext;
    final brush = editor.brushes.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteBrushDialog(name: brush.name),
    );
    if (mounted && confirmed == true) editor.brushes.delete(brush.id);
  }
}
