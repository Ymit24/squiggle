part of 'feature_kind.dart';

final class FeatureKindRectangle extends FeatureKindShape {
  FeatureKindRectangle({
    super.strokeColor,
    super.fillColor,
    super.fillOpacity,
    super.fillType,
    super.strokeWidth,
    super.strokeType,
    super.label,
    super.labelFontSize,
    super.labelVerticalAlignment,
    super.labelHorizontalAlignment,
  });

  FeatureKindRectangle.fromDataModel(super.content) : super.fromDataModel();

  @override
  String get _type => 'rectangle';

  @override
  double get _labelHeightScale => 1;

  @override
  FeatureKindRectangle clone() => FeatureKindRectangle().._copyFrom(this);

  @override
  Path _outline(Rect bounds) => Path()..addRect(bounds);

  @override
  Rect _labelBounds(Rect bounds) => _paddedLabelBounds(bounds);
}
