import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/models/node_layout.dart';

/// One-click alignment actions in equal widths.
class NodeAlignSelector extends StatelessWidget {
  const NodeAlignSelector({
    super.key,
    this.alignments = NodeAlignment.values,
    required this.onAlign,
  });

  final List<NodeAlignment> alignments;
  final ValueChanged<NodeAlignment> onAlign;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final alignment in alignments)
        Expanded(
          child: InspectorOption(
            tooltip: _alignmentTooltip(alignment),
            selectable: false,
            onPressed: () => onAlign(alignment),
            builder: (color) =>
                Icon(_alignmentIcon(alignment), size: 16, color: color),
          ),
        ),
    ],
  );
}

IconData _alignmentIcon(NodeAlignment alignment) => switch (alignment) {
  NodeAlignment.left => Icons.align_horizontal_left,
  NodeAlignment.centerHorizontal => Icons.align_horizontal_center,
  NodeAlignment.right => Icons.align_horizontal_right,
  NodeAlignment.top => Icons.align_vertical_top,
  NodeAlignment.centerVertical => Icons.align_vertical_center,
  NodeAlignment.bottom => Icons.align_vertical_bottom,
};

String _alignmentTooltip(NodeAlignment alignment) => switch (alignment) {
  NodeAlignment.left => 'Align left',
  NodeAlignment.centerHorizontal => 'Align center horizontally',
  NodeAlignment.right => 'Align right',
  NodeAlignment.top => 'Align top',
  NodeAlignment.centerVertical => 'Align center vertically',
  NodeAlignment.bottom => 'Align bottom',
};
