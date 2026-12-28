import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_field_control.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/inspector_option.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/style_color_swatch.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/feature_kinds/inspector_field.dart';

/// Moves the control of [field] off its default value.
Future<void> _operate(WidgetTester tester, InspectorField field) async {
  await switch (field) {
    InspectorFillOpacityField() => tester.drag(
      find.byType(Slider),
      const Offset(-200, 0),
    ),
    // The last color is the default stroke, the first is none.
    InspectorColorField() => tester.tap(find.byType(StyleColorSwatch).first),
    _ => tester.tap(find.byType(InspectorOption).last),
  };
  await tester.pump();
}

void main() {
  for (final (kind, storedKeys) in <(FeatureKind, Map<String, String>)>[
    (
      FeatureKindRectangle(),
      {
        'fontSize': 'labelFontSize',
        'verticalAlignment': 'labelVerticalAlignment',
        'horizontalAlignment': 'labelHorizontalAlignment',
      },
    ),
    (FeatureKindPolyline([Offset.zero, const Offset(100, 0)]), {}),
  ]) {
    testWidgets('each control of a ${kind.toDataModel()['type']} changes only '
        'the value it is for', (tester) async {
      for (final field in kind.buildInspectorFields()) {
        final before = kind.toDataModel();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: InspectorFieldControl(field: field, onChanged: field.apply),
            ),
          ),
        );
        await _operate(tester, field);

        final after = kind.toDataModel();
        expect(
          [
            for (final key in after.keys)
              if ('${after[key]}' != '${before[key]}') key,
          ],
          [storedKeys[field.fieldKey] ?? field.fieldKey],
        );
      }
    });
  }

  testWidgets('a control shows the current value', (tester) async {
    final field = FeatureKindRectangle(strokeType: StrokeType.dotted)
        .buildInspectorFields()
        .whereType<InspectorStrokeTypeField>()
        .single;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InspectorFieldControl(field: field, onChanged: (_) {}),
        ),
      ),
    );

    expect(
      [
        for (final option in tester.widgetList<InspectorOption>(
          find.byType(InspectorOption),
        ))
          option.isActive,
      ],
      [for (final type in StrokeType.values) type == StrokeType.dotted],
    );
  });
}
