import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/theme/document_colors.dart';
import 'package:squiggle_flutter/theme/squiggle_color_scheme.dart';

void main() {
  test('light strokes match their fills and stay off the canvas', () {
    final canvas = SquiggleColorScheme.light.canvasBackground;
    for (final preset
        in lightStylePresets.skip(1).where((p) => p.name != 'White')) {
      expect(preset.strokeColor, preset.fillColor, reason: preset.name);
      expect(
        canvas.computeLuminance() - preset.fillColor.computeLuminance(),
        greaterThan(0.1),
        reason: '${preset.name} fill separation',
      );
    }
  });

  test('dark and light style presets have matching lengths', () {
    expect(darkStylePresets.length, lightStylePresets.length);
    expect(stylePresetsFor(Brightness.dark), darkStylePresets);
    expect(stylePresetsFor(Brightness.light), lightStylePresets);
  });

  test('light fills reuse the dark palette vivid hues', () {
    for (var i = 2; i < darkStylePresets.length - 1; i++) {
      expect(
        lightStylePresets[i].fillColor,
        darkStylePresets[i].strokeColor,
        reason: '${lightStylePresets[i].name} fill',
      );
    }
  });

  test('white and black presets sit at opposite ends and flip', () {
    final darkWhite = darkStylePresets[1];
    final darkBlack = darkStylePresets.last;
    final lightBlack = lightStylePresets[1];
    final lightWhite = lightStylePresets.last;

    expect(darkWhite.name, 'White');
    expect(darkBlack.name, 'Black');
    expect(lightBlack.name, 'Black');
    expect(lightWhite.name, 'White');

    for (final preset in [darkWhite, darkBlack]) {
      final counterpart = preset == darkWhite ? lightBlack : lightWhite;
      expect(
        resolveDocumentStrokeColor(preset.strokeColor, Brightness.light),
        counterpart.strokeColor,
      );
      expect(
        resolveDocumentFillColor(preset.fillColor, Brightness.light),
        counterpart.fillColor,
      );
    }
  });

  test('stroke and fill colors flip across brightness by role', () {
    for (var i = 1; i < darkStylePresets.length; i++) {
      final dark = darkStylePresets[i];
      final light = lightStylePresets[i];

      expect(
        resolveDocumentStrokeColor(dark.strokeColor, Brightness.light),
        light.strokeColor,
      );
      expect(
        resolveDocumentFillColor(dark.fillColor, Brightness.light),
        light.fillColor,
      );
      expect(
        resolveDocumentFillColor(dark.strokeColor, Brightness.light),
        light.fillColor,
      );
      expect(
        resolveDocumentStrokeColor(dark.fillColor, Brightness.light),
        light.strokeColor,
      );
    }

    // Dark is canonical, so only hues flip back to their dark counterparts.
    for (var i = 2; i < darkStylePresets.length - 1; i++) {
      final dark = darkStylePresets[i];
      final light = lightStylePresets[i];
      expect(
        resolveDocumentStrokeColor(light.strokeColor, Brightness.dark),
        dark.strokeColor,
      );
      expect(
        resolveDocumentFillColor(light.fillColor, Brightness.dark),
        dark.fillColor,
      );
    }
  });

  test('dark keeps canonical white and black while light flips them', () {
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF121418);

    expect(resolveDocumentStrokeColor(white, Brightness.dark), white);
    expect(resolveDocumentFillColor(white, Brightness.dark), white);
    expect(resolveDocumentStrokeColor(black, Brightness.dark), black);
    expect(resolveDocumentFillColor(black, Brightness.dark), black);

    expect(
      resolveDocumentStrokeColor(white, Brightness.light),
      lightStylePresets[1].strokeColor,
    );
    expect(
      resolveDocumentFillColor(white, Brightness.light),
      lightStylePresets[1].fillColor,
    );
    expect(
      resolveDocumentStrokeColor(black, Brightness.light),
      lightStylePresets.last.strokeColor,
    );
    expect(
      resolveDocumentFillColor(black, Brightness.light),
      lightStylePresets.last.fillColor,
    );
  });

  test('resolvers preserve alpha and leave custom colors unchanged', () {
    final darkRedHalfAlpha = darkStylePresets[2].strokeColor.withValues(
      alpha: 0.5,
    );
    final stroke = resolveDocumentStrokeColor(
      darkRedHalfAlpha,
      Brightness.light,
    );
    final fill = resolveDocumentFillColor(darkRedHalfAlpha, Brightness.light);
    expect(stroke.a, closeTo(0.5, 0.01));
    expect(fill.a, closeTo(0.5, 0.01));
    expect(stroke, lightStylePresets[2].strokeColor.withValues(alpha: 0.5));

    const custom = Color(0xFF123456);
    expect(resolveDocumentStrokeColor(custom, Brightness.light), custom);
    expect(resolveDocumentFillColor(custom, Brightness.light), custom);
    expect(
      resolveDocumentStrokeColor(transparentStrokeColor, Brightness.light),
      transparentStrokeColor,
    );
    expect(
      resolveDocumentFillColor(transparentFillColor, Brightness.light),
      transparentFillColor,
    );
  });
}
