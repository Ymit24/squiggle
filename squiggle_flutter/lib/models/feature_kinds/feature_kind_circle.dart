part of 'feature_kind.dart';

final class FeatureKindCircle extends FeatureKind
    with
        StrokeColorCapable,
        FillColorCapable,
        FillTypeCapable,
        StrokeWidthCapable,
        StrokeTypeCapable,
        LabelCapable {
  FeatureKindCircle({
    this.strokeColor = defaultFeatureStrokeColor,
    this.fillColor = defaultFeatureFillColor,
    this.fillOpacity = defaultFillOpacity,
    this.fillType = FillType.solid,
    this.strokeWidth = defaultStrokeWidth,
    this.strokeType = StrokeType.solid,
    this.label = '',
    this.labelFontSize = _labelFontSize,
    this.labelVerticalAlignment = TextVerticalAlignment.center,
    this.labelHorizontalAlignment = TextHorizontalAlignment.center,
  });

  factory FeatureKindCircle.fromDataModel(Map<String, dynamic> content) =>
      FeatureKindCircle(
        strokeColor: _colorFromDataModel(content, 'strokeColor'),
        fillColor: _colorFromDataModel(content, 'fillColor'),
        fillOpacity: _fillOpacityFromDataModel(content),
        fillType: _fillTypeFromDataModel(content),
        strokeWidth: _doubleFromDataModel(content, 'strokeWidth'),
        strokeType: _strokeTypeFromDataModel(content),
        label: content['label'],
        labelFontSize: _doubleFromDataModel(content, 'labelFontSize'),
        labelVerticalAlignment: decodeStyleEnum(
          content['labelVerticalAlignment'],
          TextVerticalAlignment.values,
        ),
        labelHorizontalAlignment: decodeStyleEnum(
          content['labelHorizontalAlignment'],
          TextHorizontalAlignment.values,
        ),
      );

  @override
  Color strokeColor;

  @override
  Color fillColor;

  @override
  double fillOpacity;

  @override
  FillType fillType;

  @override
  double strokeWidth;

  @override
  StrokeType strokeType;

  @override
  String label;

  double labelFontSize;
  TextVerticalAlignment labelVerticalAlignment = TextVerticalAlignment.center;
  TextHorizontalAlignment labelHorizontalAlignment =
      TextHorizontalAlignment.center;

  @override
  Map<String, dynamic> toDataModel() => {
    'type': 'circle',
    'strokeColor': strokeColor.toARGB32(),
    'fillColor': fillColor.toARGB32(),
    'fillOpacity': fillOpacity,
    'fillType': fillType.name,
    'strokeWidth': strokeWidth,
    'strokeType': strokeType.name,
    'label': label,
    'labelFontSize': labelFontSize,
    'labelVerticalAlignment': labelVerticalAlignment.name,
    'labelHorizontalAlignment': labelHorizontalAlignment.name,
  };

  @override
  FeatureKindCircle clone() => FeatureKindCircle(
    strokeColor: strokeColor,
    fillColor: fillColor,
    fillOpacity: fillOpacity,
    fillType: fillType,
    strokeWidth: strokeWidth,
    strokeType: strokeType,
    label: label,
    labelFontSize: labelFontSize,
    labelVerticalAlignment: labelVerticalAlignment,
    labelHorizontalAlignment: labelHorizontalAlignment,
  );

  @override
  Offset outlinePointToward(Feature feature, Offset localPoint) =>
      ellipseOutlinePointToward(boundsFor(feature), localPoint);

  @override
  void setLabel(Feature feature, String value) {
    label = value;
    _growHeightToFitLabel(
      feature,
      value,
      _inscribedLabelBounds(feature.bounds()),
      outerHeightScale: math.sqrt2,
    );
  }

  @override
  void paint(
    Feature feature,
    Canvas canvas,
    ImageRepository imageRepository, {
    Brightness brightness = Brightness.dark,
  }) {
    final bounds = feature.bounds();
    final path = Path()..addOval(bounds);
    paintFill(
      canvas,
      path,
      Paint()..color = resolveDocumentFillColor(fillPaintColor, brightness),
      fillType,
    );
    paintStroke(
      canvas,
      path,
      Paint()
        ..color = resolveDocumentStrokeColor(strokeColor, brightness)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
      strokeType,
    );

    if (!feature.hideLabel) labelLayout(feature).paint(canvas, label);
  }

  @override
  LabelLayout labelLayout(Feature feature) => LabelLayout(
    bounds: _inscribedLabelBounds(feature.bounds()),
    fontSize: labelFontSize,
    color: _labelColor,
    horizontalAlignment: labelHorizontalAlignment,
    verticalAlignment: labelVerticalAlignment,
  );

  @override
  Iterable<InspectorField> buildInspectorFields({Feature? feature}) {
    return [
      InspectorColorField(
        fieldKey: 'strokeColor',
        label: 'Stroke Color',
        value: strokeColor,
        onColorChanged: (color) {
          strokeColor = color;
        },
      ),
      InspectorColorField(
        fieldKey: 'fillColor',
        label: 'Fill Color',
        value: fillColor,
        preset: InspectorColorPreset.fill,
        onColorChanged: (color) {
          fillColor = color;
        },
      ),
      InspectorFillTypeField(
        fieldKey: 'fillType',
        label: 'Fill Type',
        value: fillType,
        onTypeChanged: (type) => fillType = type,
      ),
      _fillOpacityField(this),
      InspectorStrokeTypeField(
        fieldKey: 'strokeType',
        label: 'Stroke Type',
        value: strokeType,
        onTypeChanged: (type) => strokeType = type,
      ),
      InspectorWidthField(
        fieldKey: 'strokeWidth',
        label: 'Stroke Width',
        value: strokeWidth,
        onWidthChanged: (width) {
          strokeWidth = width;
        },
      ),
      InspectorFontSizeField(
        fieldKey: 'fontSize',
        label: 'Font Size',
        value: labelFontSize,
        onFontSizeChanged: (size) {
          labelFontSize = size;
        },
      ),
      InspectorVerticalTextAlignmentField(
        fieldKey: 'verticalAlignment',
        label: 'Vertical Alignment',
        value: labelVerticalAlignment,
        onTextAlignChanged: (alignment) {
          labelVerticalAlignment = alignment;
        },
      ),
      InspectorHorizontalTextAlignmentField(
        fieldKey: 'horizontalAlignment',
        label: 'Horizontal Alignment',
        value: labelHorizontalAlignment,
        onTextAlignChanged: (alignment) {
          labelHorizontalAlignment = alignment;
        },
      ),
    ];
  }
}
