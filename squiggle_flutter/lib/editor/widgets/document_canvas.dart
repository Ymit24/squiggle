import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/theme.dart';
import 'package:squiggle_flutter/utils/grid.dart';

/// Paints a [Document]'s nodes on an infinite world-space grid.
class DocumentCanvas extends LeafRenderObjectWidget {
  const DocumentCanvas({
    super.key,
    required this.context,
    required this.imageRepository,
    required this.colors,
    this.gridStyle = GridStyle.lines,
  });

  final EditorContext context;
  final ImageRepository imageRepository;
  final SquiggleColorScheme colors;
  final GridStyle gridStyle;

  @override
  RenderDocumentCanvas createRenderObject(BuildContext context) {
    return RenderDocumentCanvas(
      context: this.context,
      imageRepository: imageRepository,
      colors: colors,
      gridStyle: gridStyle,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderDocumentCanvas renderObject,
  ) {
    renderObject
      ..context = this.context
      ..imageRepository = imageRepository
      ..colors = colors
      ..gridStyle = gridStyle
      ..markNeedsPaint();
  }
}

class RenderDocumentCanvas extends RenderBox {
  RenderDocumentCanvas({
    required this._context,
    required this._imageRepository,
    required this._colors,
    this._gridStyle = GridStyle.lines,
  });

  EditorContext _context;

  ImageRepository _imageRepository;

  SquiggleColorScheme _colors;

  GridStyle _gridStyle;

  StreamSubscription<void>? _imageRepaintSubscription;

  SquiggleColorScheme get colors => _colors;
  set colors(SquiggleColorScheme value) {
    if (identical(_colors, value)) return;
    _colors = value;
    markNeedsPaint();
  }

  GridStyle get gridStyle => _gridStyle;
  set gridStyle(GridStyle value) {
    if (_gridStyle == value) return;
    _gridStyle = value;
    markNeedsPaint();
  }

  EditorContext get context => _context;
  set context(EditorContext value) {
    if (identical(_context, value)) return;
    _unsubscribeFromContext();
    _context = value;
    _subscribeToContext();
    markNeedsPaint();
  }

  ImageRepository get imageRepository => _imageRepository;
  set imageRepository(ImageRepository value) {
    if (identical(_imageRepository, value)) return;
    _unsubscribeFromImageRepaints();
    _imageRepository = value;
    _subscribeToImageRepaints();
    markNeedsPaint();
  }

  @override
  void attach(covariant PipelineOwner owner) {
    super.attach(owner);
    _subscribeToContext();
    _subscribeToImageRepaints();
  }

  @override
  void detach() {
    _unsubscribeFromContext();
    _unsubscribeFromImageRepaints();
    super.detach();
  }

  @override
  void performLayout() {
    size = constraints.biggest.isFinite
        ? constraints.constrain(constraints.biggest)
        : constraints.constrain(
            Size(constraints.maxWidth, constraints.maxHeight),
          );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final document = _context.document;
    final camera = _context.camera;

    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.clipRect(Offset.zero & size);
    _drawBackground(canvas);

    canvas.save();
    _applyWorldTransform(canvas);
    if (_gridStyle != GridStyle.off) {
      paintAdaptiveGrid(
        canvas,
        size: size,
        location: _context.camera.location,
        zoom: _context.camera.zoom,
        minorColor: _colors.canvasGridMinor,
        majorColor: _colors.canvasGridMajor,
        style: _gridStyle,
      );
    }
    _paintNodes(canvas, document);
    _context.tool.activeTool.paint(canvas, camera, _context, _imageRepository);
    canvas.restore();

    canvas.restore();
  }

  void _subscribeToContext() {
    _context.addListener(markNeedsPaint);
  }

  void _unsubscribeFromContext() {
    _context.removeListener(markNeedsPaint);
  }

  void _subscribeToImageRepaints() {
    _imageRepaintSubscription ??= _imageRepository.repaintStream.listen(
      (_) => markNeedsPaint(),
    );
  }

  void _unsubscribeFromImageRepaints() {
    _imageRepaintSubscription?.cancel();
    _imageRepaintSubscription = null;
  }

  void _applyWorldTransform(Canvas canvas) {
    final zoom = _context.camera.zoom;
    if (zoom <= 0) return;

    final location = _context.camera.location;
    canvas.scale(1 / zoom, 1 / zoom);
    canvas.translate(-location.dx, -location.dy);
  }

  void _drawBackground(Canvas canvas) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = _colors.canvasBackground,
    );
  }

  void _paintNodes(Canvas canvas, Document document) {
    final zoom = _context.camera.zoom;
    if (zoom <= 0) return;

    final visibleWorld = Rect.fromLTWH(
      _context.camera.location.dx,
      _context.camera.location.dy,
      size.width * zoom,
      size.height * zoom,
    );

    final brightness = _colors.canvasBackground.computeLuminance() < 0.5
        ? Brightness.dark
        : Brightness.light;
    for (final node in document.nodes) {
      final worldBounds = node.localBounds();
      if (!worldBounds.overlaps(visibleWorld)) continue;

      node.paint(
        canvas,
        _imageRepository,
        visibleWorld: visibleWorld,
        brightness: brightness,
      );
    }
  }
}
