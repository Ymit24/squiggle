import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/text_position_cell.dart';
import 'package:squiggle_flutter/models/text_alignment.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Places text inside a shape on both axes with one click, as a 3 x 3 grid.
class TextPositionSelector extends StatelessWidget {
  const TextPositionSelector({
    super.key,
    required this.vertical,
    required this.horizontal,
    required this.onSelected,
  });

  /// The current alignments, or null on an axis where they are mixed.
  final TextVerticalAlignment? vertical;
  final TextHorizontalAlignment? horizontal;
  final void Function(TextVerticalAlignment, TextHorizontalAlignment)
  onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = context.squiggleTheme;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: theme.colors.base,
        borderRadius: BorderRadius.circular(theme.radii.button),
      ),
      child: Column(
        children: [
          for (final v in TextVerticalAlignment.values)
            Expanded(
              child: Row(
                children: [
                  for (final h in TextHorizontalAlignment.values)
                    Expanded(
                      child: TextPositionCell(
                        vertical: v,
                        horizontal: h,
                        isActive: v == vertical && h == horizontal,
                        onPressed: () => onSelected(v, h),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
