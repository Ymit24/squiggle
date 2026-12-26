import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:squiggle_flutter/editor/click_target.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/grouping_commands.dart';
import 'package:squiggle_flutter/editor/layer_order_commands.dart';
import 'package:squiggle_flutter/editor/layout_commands.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_layout.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/services/clipboard.dart';
import 'package:squiggle_flutter/services/duplicate_nodes.dart';
import 'package:squiggle_flutter/widgets/squiggle_context_menu.dart';
import 'package:squiggle_flutter/widgets/squiggle_menu_divider.dart';
import 'package:squiggle_flutter/widgets/squiggle_menu_group_label.dart';
import 'package:squiggle_flutter/widgets/squiggle_menu_item.dart';

/// Opens the canvas menu at [localScreenPosition], first selecting the node
/// there unless it is already selected.
void showCanvasContextMenu(
  BuildContext context, {
  required EditorContext editorContext,
  required Offset localScreenPosition,
  required ImageRepository imageRepository,
}) {
  final node = editorContext.document.nodeAtPoint(
    editorContext.camera.screenToWorld(localScreenPosition),
  );
  if (node != null &&
      !ResolvedSelection.of(editorContext).nodes.contains(node)) {
    final (:target, :scope) = clickTarget(editorContext, node);
    editorContext.selection
      ..enterGroup(scope)
      ..setSelection([target]);
  }

  showSquiggleContextMenu(
    context: context,
    builder: (_) => ContextMenu(
      localScreenPosition: localScreenPosition,
      editorContext: editorContext,
      imageRepository: imageRepository,
    ),
  );
}

class ContextMenu extends StatelessWidget {
  const ContextMenu({
    super.key,
    required this.localScreenPosition,
    required this.editorContext,
    required this.imageRepository,
  });
  final Offset localScreenPosition;
  final EditorContext editorContext;
  final ImageRepository imageRepository;

  @override
  Widget build(BuildContext context) => SquiggleContextMenu(
    position: localScreenPosition,
    children: _buildMenuItems(context),
  );

  void _copy(BuildContext context, {bool cut = false}) {
    if (cut) {
      cutSelectedNodesToClipboard(
        context: editorContext,
        imageRepository: imageRepository,
      );
    } else {
      copySelectedNodesToClipboard(
        context: editorContext,
        imageRepository: imageRepository,
      );
    }
    Navigator.of(context).pop();
  }

  void _paste(BuildContext context) {
    pasteFromClipboard(
      context: editorContext,
      imageRepository: imageRepository,
    );
    Navigator.of(context).pop();
  }

  List<Widget> _buildHistoryItems(BuildContext context) => [
    SquiggleMenuItem(
      label: 'Undo',
      icon: LucideIcons.undo2,
      shortcut: '⌘Z',
      onPressed: editorContext.history.canUndo
          ? () {
              editorContext.undo();
              Navigator.of(context).pop();
            }
          : null,
    ),
    SquiggleMenuItem(
      label: 'Redo',
      icon: LucideIcons.redo2,
      shortcut: '⇧⌘Z',
      onPressed: editorContext.history.canRedo
          ? () {
              editorContext.redo();
              Navigator.of(context).pop();
            }
          : null,
    ),
    const SquiggleMenuDivider(),
  ];

  /// Kind-specific commands shared by the whole selection.
  List<Widget> _buildFeatureActionItems(BuildContext context) {
    final features = ResolvedSelection.of(editorContext).features;
    if (features.isEmpty) return const [];
    final groups = FeatureAction.sharedBy(features);
    if (groups.isEmpty) return const [];

    return [
      for (final group in groups)
        SquiggleMenuItem(
          label: group.first.label,
          icon: group.first.icon,
          onPressed: () => _runFeatureActions(context, features, group),
        ),
      const SquiggleMenuDivider(),
    ];
  }

  void _runFeatureActions(
    BuildContext context,
    List<Feature> features,
    List<FeatureAction> group,
  ) {
    editorContext.history.run(group.first.label, (transaction) {
      transaction.watch(features);
      for (final action in group) {
        action.run();
      }
    });
    Navigator.of(context).pop();
  }

  List<Widget> _buildGroupingItems(BuildContext context) => [
    SquiggleMenuItem(
      label: 'Group',
      icon: LucideIcons.group,
      shortcut: '⌘G',
      onPressed: canGroupSelectedNodes(editorContext)
          ? () {
              groupSelectedNodes(editorContext);
              Navigator.of(context).pop();
            }
          : null,
    ),
    SquiggleMenuItem(
      label: 'Ungroup',
      icon: LucideIcons.ungroup,
      shortcut: '⇧⌘G',
      onPressed: canUngroupSelectedNodes(editorContext)
          ? () {
              ungroupSelectedNodes(editorContext);
              Navigator.of(context).pop();
            }
          : null,
    ),
    SquiggleMenuItem(
      label: 'Select Parent Group',
      icon: LucideIcons.squareDashed,
      shortcut: 'Esc',
      onPressed: ResolvedSelection.of(editorContext).enteredGroup != null
          ? () {
              editorContext.escapeSelection();
              Navigator.of(context).pop();
            }
          : null,
    ),
  ];

  List<Widget> _buildLayoutItems(BuildContext context) {
    final canAlign = canAlignSelection(editorContext);

    void apply(VoidCallback layout) {
      layout();
      Navigator.of(context).pop();
    }

    return [
      const SquiggleMenuGroupLabel(label: 'Align'),
      for (final (alignment, label, icon) in [
        (NodeAlignment.left, 'Left', Icons.align_horizontal_left),
        (
          NodeAlignment.centerHorizontal,
          'Center',
          Icons.align_horizontal_center,
        ),
        (NodeAlignment.right, 'Right', Icons.align_horizontal_right),
        (NodeAlignment.top, 'Top', Icons.align_vertical_top),
        (NodeAlignment.centerVertical, 'Middle', Icons.align_vertical_center),
        (NodeAlignment.bottom, 'Bottom', Icons.align_vertical_bottom),
      ])
        SquiggleMenuItem(
          label: label,
          icon: icon,
          onPressed: canAlign
              ? () => apply(() => alignSelection(editorContext, alignment))
              : null,
        ),
      const SquiggleMenuDivider(),
      const SquiggleMenuGroupLabel(label: 'Distribute'),
      for (final (distribution, label, icon) in [
        (
          NodeDistribution.horizontal,
          'Horizontally',
          Icons.horizontal_distribute,
        ),
        (NodeDistribution.vertical, 'Vertically', Icons.vertical_distribute),
      ])
        SquiggleMenuItem(
          label: label,
          icon: icon,
          onPressed: canDistributeSelection(editorContext)
              ? () => apply(
                  () => distributeSelection(editorContext, distribution),
                )
              : null,
        ),
    ];
  }

  List<Widget> _buildMenuItems(BuildContext context) {
    final selection = editorContext.selection;

    if (selection.isEmpty) {
      return [
        ..._buildHistoryItems(context),
        SquiggleMenuItem(
          label: 'Select All',
          icon: LucideIcons.mousePointer,
          shortcut: '⌘A',
          onPressed: () {
            editorContext.selectAll();
            // dismiss the context menu
            Navigator.of(context).pop();
          },
        ),
        SquiggleMenuDivider(),

        SquiggleMenuItem(
          label: 'Paste',
          icon: LucideIcons.clipboard,
          shortcut: '⌘V',
          onPressed: () => _paste(context),
        ),
      ];
    }

    return [
      ..._buildHistoryItems(context),
      SquiggleMenuItem(
        label: 'Cut',
        icon: LucideIcons.scissors,
        shortcut: '⌘X',
        onPressed: () => _copy(context, cut: true),
      ),
      SquiggleMenuItem(
        label: 'Duplicate',
        icon: LucideIcons.copy,
        shortcut: '⌘D',
        onPressed: canDuplicateSelectedNodes(editorContext)
            ? () {
                duplicateSelectedNodes(editorContext);
                Navigator.of(context).pop();
              }
            : null,
      ),
      SquiggleMenuItem(
        label: 'Copy',
        icon: LucideIcons.file,
        shortcut: '⌘C',
        onPressed: () => _copy(context),
      ),
      SquiggleMenuItem(
        label: 'Paste',
        icon: LucideIcons.clipboard,
        shortcut: '⌘V',
        onPressed: () => _paste(context),
      ),
      const SquiggleMenuDivider(),
      ..._buildFeatureActionItems(context),
      ..._buildGroupingItems(context),
      const SquiggleMenuDivider(),
      SquiggleMenuItem(
        label: 'Bring backward',
        icon: LucideIcons.layers,
        shortcut: '⌘[',
        onPressed: canReorderSelectedNodes(editorContext, LayerOrder.backward)
            ? () {
                reorderSelectedNodes(editorContext, LayerOrder.backward);
                Navigator.of(context).pop();
              }
            : null,
      ),
      SquiggleMenuItem(
        label: 'Bring forward',
        icon: LucideIcons.layers,
        shortcut: '⌘]',
        onPressed: canReorderSelectedNodes(editorContext, LayerOrder.forward)
            ? () {
                reorderSelectedNodes(editorContext, LayerOrder.forward);
                Navigator.of(context).pop();
              }
            : null,
      ),
      SquiggleMenuItem(
        label: 'Send to Back',
        icon: LucideIcons.layers,
        shortcut: '⌘⌥[',
        onPressed: canReorderSelectedNodes(editorContext, LayerOrder.back)
            ? () {
                reorderSelectedNodes(editorContext, LayerOrder.back);
                Navigator.of(context).pop();
              }
            : null,
      ),
      SquiggleMenuItem(
        label: 'Bring to Front',
        icon: LucideIcons.layers,
        shortcut: '⌘⌥]',
        onPressed: canReorderSelectedNodes(editorContext, LayerOrder.front)
            ? () {
                reorderSelectedNodes(editorContext, LayerOrder.front);
                Navigator.of(context).pop();
              }
            : null,
      ),
      const SquiggleMenuDivider(),
      ..._buildLayoutItems(context),
      const SquiggleMenuDivider(),
      SquiggleMenuItem(
        label: 'Delete',
        icon: LucideIcons.trash2,
        danger: true,
        shortcut: '⌫',
        onPressed: () {
          editorContext.deleteSelection();
          Navigator.of(context).pop();
        },
      ),
    ];
  }
}
