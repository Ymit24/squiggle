import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_segments.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/stroke_type_preview.dart';
import 'package:squiggle_flutter/models/stroke_type.dart';

class StrokeTypeSelector extends StatelessWidget {
  const StrokeTypeSelector({
    super.key,
    required this.activeType,
    required this.isMixed,
    required this.onTypeSelected,
  });

  final StrokeType? activeType;
  final bool isMixed;
  final ValueChanged<StrokeType> onTypeSelected;

  @override
  Widget build(BuildContext context) => InspectorSegments(
    options: StrokeType.values,
    active: isMixed ? null : activeType,
    tooltipFor: (type) => switch (type) {
      StrokeType.solid => 'Solid',
      StrokeType.dashed => 'Dashed',
      StrokeType.dotted => 'Dotted',
    },
    onSelected: onTypeSelected,
    builder: (type, color) => StrokeTypePreview(type: type, color: color),
  );
}
