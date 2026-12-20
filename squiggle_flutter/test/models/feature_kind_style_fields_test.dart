import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/feature.dart';

/// Stroke type, fill type and fill opacity persist and clone the same way on
/// every kind that supports them.
void main() {
  final factories = <String, FeatureKind Function()>{
    'rectangle': () => FeatureKindRectangle(),
    'circle': () => FeatureKindCircle(),
    'polyline': () => FeatureKindPolyline([
      Offset.zero,
      const Offset(100, 0),
      const Offset(100, 100),
    ]),
  };
  FeatureKind decode(String name, Map<String, dynamic> data) => switch (name) {
    'rectangle' => FeatureKindRectangle.fromDataModel(data),
    'circle' => FeatureKindCircle.fromDataModel(data),
    _ => FeatureKindPolyline.fromDataModel(data),
  };

  for (final entry in factories.entries) {
    final name = entry.key;
    FeatureKind fresh() => entry.value();
    FeatureKind roundTrip(FeatureKind kind) => decode(name, kind.toDataModel());

    test('$name stroke type defaults to solid and round trips', () {
      expect((fresh() as StrokeTypeCapable).strokeType, StrokeType.solid);
      final data = fresh().toDataModel()..remove('strokeType');
      expect(
        (decode(name, data) as StrokeTypeCapable).strokeType,
        StrokeType.solid,
      );
      data['strokeType'] = 'unknown';
      expect(
        (decode(name, data) as StrokeTypeCapable).strokeType,
        StrokeType.solid,
      );
      for (final type in StrokeType.values) {
        final kind = fresh();
        (kind as StrokeTypeCapable).strokeType = type;
        expect(kind.toDataModel()['strokeType'], type.name);
        expect((roundTrip(kind) as StrokeTypeCapable).strokeType, type);
        expect((kind.clone() as StrokeTypeCapable).strokeType, type);
      }
    });

    test('$name fill opacity defaults to opaque, round trips and clamps', () {
      expect((fresh() as FillColorCapable).fillOpacity, 1);
      final data = fresh().toDataModel()..remove('fillOpacity');
      expect((decode(name, data) as FillColorCapable).fillOpacity, 1);
      for (final opacity in [0.0, 0.35, 1.0]) {
        final kind = fresh();
        (kind as FillColorCapable).fillOpacity = opacity;
        expect(kind.toDataModel()['fillOpacity'], opacity);
        expect((roundTrip(kind) as FillColorCapable).fillOpacity, opacity);
        expect((kind.clone() as FillColorCapable).fillOpacity, opacity);
      }
      data['fillOpacity'] = 1.5;
      expect((decode(name, data) as FillColorCapable).fillOpacity, 1);
      data['fillOpacity'] = -0.5;
      expect((decode(name, data) as FillColorCapable).fillOpacity, 0);
    });

    test('$name opacity only affects the painted fill', () {
      final kind = fresh() as FillColorCapable;
      kind.fillOpacity = 0.5;
      expect(kind.fillPaintColor.a, closeTo(0.5, 0.001));
      expect(kind.hasVisibleFill, isTrue);
      kind.fillOpacity = 0;
      expect(kind.hasVisibleFill, isFalse);
    });

    if (fresh() is! FillTypeCapable) continue;
    test('$name fill type defaults to solid and round trips', () {
      expect((fresh() as FillTypeCapable).fillType, FillType.solid);
      final data = fresh().toDataModel()..remove('fillType');
      expect((decode(name, data) as FillTypeCapable).fillType, FillType.solid);
      data['fillType'] = 'unknown';
      expect((decode(name, data) as FillTypeCapable).fillType, FillType.solid);
      for (final type in FillType.values) {
        final kind = fresh();
        (kind as FillTypeCapable).fillType = type;
        expect(kind.toDataModel()['fillType'], type.name);
        expect((roundTrip(kind) as FillTypeCapable).fillType, type);
        expect((kind.clone() as FillTypeCapable).fillType, type);
      }
    });
  }
}
