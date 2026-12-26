part of 'feature_kind.dart';

final class FeatureKindImage extends FeatureKind
    with StrokeColorCapable, StrokeWidthCapable {
  FeatureKindImage(
    this.imageId, {
    this.strokeColor = transparentStrokeColor,
    this.strokeWidth = defaultStrokeWidth,
  });

  factory FeatureKindImage.fromDataModel(Map<String, dynamic> content) =>
      FeatureKindImage(
        content['imageId'] as String,
        strokeColor: _colorFromDataModel(content, 'strokeColor'),
        strokeWidth: _doubleFromDataModel(content, 'strokeWidth'),
      );

  String imageId;
  @override
  Color strokeColor;
  @override
  double strokeWidth;

  @override
  Map<String, dynamic> toDataModel() => {
    'type': 'image',
    'imageId': imageId,
    'strokeColor': strokeColor.toARGB32(),
    'strokeWidth': strokeWidth,
  };

  @override
  FeatureKindImage clone() => FeatureKindImage(
    imageId,
    strokeColor: strokeColor,
    strokeWidth: strokeWidth,
  );

  @override
  void paint(
    Feature feature,
    Canvas canvas,
    ImageRepository imageRepository, {
    required Brightness brightness,
  }) {
    final bounds = feature.bounds();
    final image = imageRepository.getCached(imageId);
    if (image != null) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        bounds,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      imageRepository.requestImage(imageId);
      canvas.drawRect(bounds, Paint()..color = SquiggleColors.surface1);
    }

    if (hasVisibleStroke) {
      canvas.drawRect(
        bounds,
        Paint()
          ..color = resolveDocumentStrokeColor(strokeColor, brightness)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
    }
  }

  @override
  Iterable<InspectorField> buildInspectorFields({Feature? feature}) => [
    InspectorColorField(
      fieldKey: 'strokeColor',
      label: 'Stroke Color',
      value: strokeColor,
      onColorChanged: (color) => strokeColor = color,
    ),
    InspectorWidthField(
      fieldKey: 'strokeWidth',
      label: 'Stroke Width',
      value: strokeWidth,
      onWidthChanged: (width) => strokeWidth = width,
    ),
  ];
}
