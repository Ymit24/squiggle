import 'package:flutter/material.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview_frame.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

class DocumentPreview extends StatelessWidget {
  const DocumentPreview({
    super.key,
    required this.nodes,
    required this.view,
    required this.imageRepository,
  });

  final List<Node> nodes;

  /// The world-space area to show, normally the document's saved camera view.
  final Rect view;
  final ImageRepository imageRepository;

  @override
  Widget build(BuildContext context) {
    final colors = context.squiggleTheme.colors;
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CustomPaint(
          painter: _DocumentPreviewPainter(
            nodes: nodes,
            view: view,
            imageRepository: imageRepository,
            backgroundColor: colors.canvasBackground,
            dotColor: colors.canvasGridMajor,
            markerColor: colors.subtext0,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _DocumentPreviewPainter extends CustomPainter {
  _DocumentPreviewPainter({
    required this.nodes,
    required this.view,
    required this.imageRepository,
    required this.backgroundColor,
    required this.dotColor,
    required this.markerColor,
  }) : super(repaint: imageRepository.decodedImages);

  final List<Node> nodes;
  final Rect view;
  final ImageRepository imageRepository;
  final Color backgroundColor;
  final Color dotColor;
  final Color markerColor;

  static const _dotGap = 22.0;
  static const _dotRadius = 1.1;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    _drawDotGrid(canvas, size);

    if (nodes.isEmpty) return;

    final frame = DocumentPreviewFrame.camera(nodes, view, size);

    canvas.save();
    canvas.translate(frame.offset.dx, frame.offset.dy);
    canvas.scale(frame.scale);
    for (final node in frame.nodes) {
      node.paint(canvas, imageRepository);
    }
    _drawMarkers(canvas, frame.markers);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DocumentPreviewPainter oldDelegate) {
    return oldDelegate.nodes != nodes ||
        oldDelegate.view != view ||
        oldDelegate.imageRepository != imageRepository ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.markerColor != markerColor;
  }

  void _drawMarkers(Canvas canvas, List<Rect> markers) {
    final path = Path();
    for (final marker in markers) {
      path.addRect(marker);
    }
    canvas.drawPath(path, Paint()..color = markerColor);
  }

  void _drawDotGrid(Canvas canvas, Size size) {
    final paint = Paint()..color = dotColor.withValues(alpha: 0.55);
    for (var y = _dotGap / 2; y < size.height; y += _dotGap) {
      for (var x = _dotGap / 2; x < size.width; x += _dotGap) {
        canvas.drawCircle(Offset(x, y), _dotRadius, paint);
      }
    }
  }
}
