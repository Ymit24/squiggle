import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/models/node_layout.dart';

/// One-click distribution actions in equal widths.
class NodeDistributeSelector extends StatelessWidget {
  const NodeDistributeSelector({super.key, required this.onDistribute});

  final ValueChanged<NodeDistribution> onDistribute;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final distribution in NodeDistribution.values)
        Expanded(
          child: InspectorOption(
            tooltip: switch (distribution) {
              NodeDistribution.horizontal => 'Distribute horizontally',
              NodeDistribution.vertical => 'Distribute vertically',
            },
            selectable: false,
            onPressed: () => onDistribute(distribution),
            builder: (color) => Icon(
              switch (distribution) {
                NodeDistribution.horizontal => Icons.horizontal_distribute,
                NodeDistribution.vertical => Icons.vertical_distribute,
              },
              size: 16,
              color: color,
            ),
          ),
        ),
    ],
  );
}
