import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/node_layout.dart';

/// One-click distribution actions in equal widths.
class NodeDistributeSelector extends StatelessWidget {
  const NodeDistributeSelector({super.key, required this.onDistribute});

  final ValueChanged<NodeDistribution> onDistribute;

  @override
  Widget build(BuildContext context) => InspectorSegments.actions(
    options: NodeDistribution.values,
    tooltipFor: (distribution) => switch (distribution) {
      NodeDistribution.horizontal => 'Distribute horizontally',
      NodeDistribution.vertical => 'Distribute vertically',
    },
    onSelected: onDistribute,
    builder: (distribution, color) => Icon(
      switch (distribution) {
        NodeDistribution.horizontal => Icons.horizontal_distribute,
        NodeDistribution.vertical => Icons.vertical_distribute,
      },
      size: 16,
      color: color,
    ),
  );
}
