import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/feature.dart';

/// The icon for [endCap] on the start or end of a line.
IconData lineEndCapIcon(LineEndCap endCap, {required bool isStart}) =>
    switch (endCap) {
      LineEndCap.rounded => Icons.horizontal_rule_rounded,
      LineEndCap.arrow when isStart => Icons.arrow_back_rounded,
      LineEndCap.arrow => Icons.arrow_forward_rounded,
    };

class LineEndCapSelector extends StatelessWidget {
  const LineEndCapSelector({
    super.key,
    required this.activeEndCap,
    required this.isMixed,
    required this.isStart,
    required this.onEndCapSelected,
  });

  final LineEndCap? activeEndCap;
  final bool isMixed;
  final bool isStart;
  final ValueChanged<LineEndCap> onEndCapSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: LineEndCap.values,
    active: isMixed ? null : activeEndCap,
    tooltipFor: (endCap) => switch (endCap) {
      LineEndCap.rounded => isStart ? 'Round start' : 'Round end',
      LineEndCap.arrow => isStart ? 'Arrow start' : 'Arrow end',
    },
    onSelected: onEndCapSelected,
    builder: (endCap, color) =>
        Icon(lineEndCapIcon(endCap, isStart: isStart), size: 16, color: color),
  );
}
