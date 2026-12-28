import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/models/text_alignment.dart';

class TextHorizontalAlignmentSelector extends StatelessWidget {
  const TextHorizontalAlignmentSelector({
    super.key,
    required this.activeAlignment,
    required this.isMixed,
    required this.onAlignmentSelected,
  });

  final TextHorizontalAlignment? activeAlignment;
  final bool isMixed;
  final ValueChanged<TextHorizontalAlignment> onAlignmentSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: TextHorizontalAlignment.values,
    active: isMixed ? null : activeAlignment,
    tooltipFor: (alignment) => switch (alignment) {
      TextHorizontalAlignment.left => 'Align text left',
      TextHorizontalAlignment.center => 'Align text center',
      TextHorizontalAlignment.right => 'Align text right',
    },
    onSelected: onAlignmentSelected,
    builder: (alignment, color) => Icon(
      switch (alignment) {
        TextHorizontalAlignment.left => Icons.format_align_left,
        TextHorizontalAlignment.center => Icons.format_align_center,
        TextHorizontalAlignment.right => Icons.format_align_right,
      },
      size: 15,
      color: color,
    ),
  );
}
