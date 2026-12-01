import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';

void main() {
  test('dark and light style presets have matching lengths', () {
    expect(darkStylePresets.length, lightStylePresets.length);
    expect(stylePresetsFor(Brightness.dark), darkStylePresets);
    expect(stylePresetsFor(Brightness.light), lightStylePresets);
  });

  test('resolveDocumentColor flips preset colors across brightness', () {
    for (var i = 1; i < darkStylePresets.length; i++) {
      final dark = darkStylePresets[i];
      final light = lightStylePresets[i];

      expect(
        resolveDocumentColor(dark.strokeColor, Brightness.light),
        light.strokeColor,
      );
      expect(
        resolveDocumentColor(light.strokeColor, Brightness.dark),
        dark.strokeColor,
      );
      expect(
        resolveDocumentColor(dark.fillColor, Brightness.light),
        light.fillColor,
      );
      expect(
        resolveDocumentColor(light.fillColor, Brightness.dark),
        dark.fillColor,
      );
    }
  });

  test('resolveDocumentColor preserves alpha and leaves custom/transparent unchanged', () {
    final darkRedHalfAlpha = darkStylePresets[2].strokeColor.withValues(alpha: 0.5);
    final resolved = resolveDocumentColor(darkRedHalfAlpha, Brightness.light);
    expect(resolved.toARGB32() & 0x00FFFFFF, lightStylePresets[2].strokeColor.toARGB32() & 0x00FFFFFF);
    expect(resolved.a, closeTo(0.5, 0.01));

    const custom = Color(0xFF123456);
    expect(resolveDocumentColor(custom, Brightness.light), custom);
    expect(resolveDocumentColor(transparentStrokeColor, Brightness.light), transparentStrokeColor);
  });
}
