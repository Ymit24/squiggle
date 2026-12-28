part of 'feature_kind.dart';

final class FeatureKindCircle extends FeatureKindShape {
  FeatureKindCircle({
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

  FeatureKindCircle.fromDataModel(super.content) : super.fromDataModel();

  @override
  String get _type => 'circle';

  @override
  double get _labelHeightScale => math.sqrt2;

  @override
  FeatureKindCircle clone() => FeatureKindCircle().._copyFrom(this);

  @override
  Offset outlinePointToward(Feature feature, Offset localPoint) =>
      ellipseOutlinePointToward(boundsFor(feature), localPoint);

  @override
  Path _outline(Rect bounds) => Path()..addOval(bounds);

  @override
  Rect _labelBounds(Rect bounds) => _inscribedLabelBounds(bounds);
}
