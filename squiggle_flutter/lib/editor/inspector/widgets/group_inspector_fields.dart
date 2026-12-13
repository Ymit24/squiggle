import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_shell.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';
import 'package:squiggle_flutter/widgets/squiggle_text_field.dart';

/// Name and ungroup controls for one selected [group].
class GroupInspectorFields extends StatefulWidget {
  const GroupInspectorFields({
    super.key,
    required this.editorContext,
    required this.group,
  });

  final EditorContext editorContext;
  final Group group;

  @override
  State<GroupInspectorFields> createState() => _GroupInspectorFieldsState();
}

class _GroupInspectorFieldsState extends State<GroupInspectorFields> {
  late final _controller = TextEditingController(text: widget.group.name);
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) _rename();
    });
  }

  /// Shows renames made elsewhere, such as by undo, unless the user is typing.
  @override
  void didUpdateWidget(GroupInspectorFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus) _controller.text = widget.group.name ?? '';
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: context.squiggleTheme.spacing.panelSectionSpacing,
    children: [
      InspectorFieldShell(
        label: 'Group name',
        child: SquiggleTextField(
          controller: _controller,
          focusNode: _focusNode,
          hintText: 'Group',
          compact: true,
          onSubmitted: (_) => _rename(),
        ),
      ),
      SquiggleButton(
        onPressed: () => ungroupSelectedNodes(widget.editorContext),
        icon: Icons.layers_clear_outlined,
        label: 'Ungroup',
        variant: SquiggleButtonVariant.secondary,
      ),
    ],
  );

  /// Renames the group as one undoable step; a blank name restores the
  /// default. Focus can leave the field as a drag begins, in which case the
  /// rename joins that edit.
  void _rename() {
    final text = _controller.text.trim();
    final name = text.isEmpty ? null : text;
    if (name == widget.group.name) return;
    final history = widget.editorContext.history;
    if (history.isActive) {
      widget.group.name = name;
    } else {
      history.run('Rename group', (_) => widget.group.name = name);
    }
  }
}
