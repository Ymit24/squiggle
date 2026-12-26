part of 'feature_kind.dart';

/// A closed outline that fills its bounds and can hold a label.
sealed class FeatureKindShape extends FeatureKind
    with
        StrokeColorCapable,
        FillColorCapable,
        FillTypeCapable,
        StrokeWidthCapable,
        StrokeTypeCapable,
        LabelCapable {
  FeatureKindShape({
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

  FeatureKindShape.fromDataModel(Map<String, dynamic> content)
    : strokeColor = _colorFromDataModel(content, 'strokeColor'),
      fillColor = _colorFromDataModel(content, 'fillColor'),
      fillOpacity = _fillOpacityFromDataModel(content),
      fillType = _fillTypeFromDataModel(content),
      strokeWidth = _doubleFromDataModel(content, 'strokeWidth'),
      strokeType = _strokeTypeFromDataModel(content),
      label = content['label'],
      labelFontSize = _doubleFromDataModel(content, 'labelFontSize'),
      labelVerticalAlignment = decodeStyleEnum(
        content['labelVerticalAlignment'],
        TextVerticalAlignment.values,
      ),
      labelHorizontalAlignment = decodeStyleEnum(
        content['labelHorizontalAlignment'],
        TextHorizontalAlignment.values,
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
  TextVerticalAlignment labelVerticalAlignment;
  TextHorizontalAlignment labelHorizontalAlignment;

  /// The name this shape is stored under.
  String get _type;

  /// How much taller the shape is than the padded box its label fits in.
  double get _labelHeightScale;

  @override
  Map<String, dynamic> toDataModel() => {
    'type': _type,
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
  void setLabel(Feature feature, String value) {
    label = value;
    if (value.isEmpty) return;

    final labelWidth = _labelBounds(feature.bounds()).width;
    final requiredHeight =
        (_measuredLabelHeight(value, labelWidth) + 2 * _labelPadding) *
        _labelHeightScale;
    if (requiredHeight <= feature.height) return;
    feature.editFrame(() => feature.size = Size(feature.width, requiredHeight));
  }

  @override
  void paint(
    Feature feature,
    Canvas canvas,
    ImageRepository imageRepository, {
    required Brightness brightness,
  }) {
    final path = _outline(feature.bounds());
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

    if (!feature.hideLabel) {
      labelLayout(feature).paint(canvas, label, color: labelColor(brightness));
    }
  }

  @override
  Color labelColor(Brightness brightness) => _labelColor;

  @override
  LabelLayout labelLayout(Feature feature) => LabelLayout(
    bounds: _labelBounds(feature.bounds()),
    fontSize: labelFontSize,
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

  Path _outline(Rect bounds);

  Rect _labelBounds(Rect bounds);

  void _copyFrom(FeatureKindShape other) {
    strokeColor = other.strokeColor;
    fillColor = other.fillColor;
    fillOpacity = other.fillOpacity;
    fillType = other.fillType;
    strokeWidth = other.strokeWidth;
    strokeType = other.strokeType;
    label = other.label;
    labelFontSize = other.labelFontSize;
    labelVerticalAlignment = other.labelVerticalAlignment;
    labelHorizontalAlignment = other.labelHorizontalAlignment;
  }
}
