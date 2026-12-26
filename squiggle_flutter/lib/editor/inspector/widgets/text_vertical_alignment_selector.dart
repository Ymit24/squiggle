import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/text_alignment.dart';

class TextVerticalAlignmentSelector extends StatelessWidget {
  const TextVerticalAlignmentSelector({
    super.key,
    required this.activeAlignment,
    required this.isMixed,
    required this.onAlignmentSelected,
  });

  final TextVerticalAlignment? activeAlignment;
  final bool isMixed;
  final ValueChanged<TextVerticalAlignment> onAlignmentSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: TextVerticalAlignment.values,
    active: isMixed ? null : activeAlignment,
    tooltipFor: (alignment) => switch (alignment) {
      TextVerticalAlignment.top => 'Align text top',
      TextVerticalAlignment.center => 'Align text middle',
      TextVerticalAlignment.bottom => 'Align text bottom',
    },
    onSelected: onAlignmentSelected,
    builder: (alignment, color) => Icon(
      switch (alignment) {
        TextVerticalAlignment.top => Icons.vertical_align_top,
        TextVerticalAlignment.center => Icons.vertical_align_center,
        TextVerticalAlignment.bottom => Icons.vertical_align_bottom,
      },
      size: 15,
      color: color,
    ),
  );
}
