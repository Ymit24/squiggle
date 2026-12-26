import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:squiggle_flutter/document_library/widgets/empty_document_preview_glyph.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// A document's [thumbnail] over a dotted canvas, or a glyph without one.
class DocumentPreview extends StatelessWidget {
  const DocumentPreview({super.key, required this.thumbnail});

  final Uint8List? thumbnail;

  @override
  Widget build(BuildContext context) {
    final colors = context.squiggleTheme.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: CustomPaint(
        painter: _DotGridPainter(
          backgroundColor: colors.canvasBackground,
          dotColor: colors.canvasGridMajor,
        ),
        child: switch (thumbnail) {
          final png? => Image.memory(
            png,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
          null => const Center(child: EmptyDocumentPreviewGlyph()),
        },
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({
    required this.backgroundColor,
    required this.dotColor,
  });

  final Color backgroundColor;
  final Color dotColor;

  static const _gap = 22.0;
  static const _radius = 1.1;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    final paint = Paint()..color = dotColor.withValues(alpha: 0.55);
    for (var y = _gap / 2; y < size.height; y += _gap) {
      for (var x = _gap / 2; x < size.width; x += _gap) {
        canvas.drawCircle(Offset(x, y), _radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.dotColor != dotColor;
}
