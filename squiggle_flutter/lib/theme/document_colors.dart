import 'package:flutter/widgets.dart';

export 'package:squiggle_flutter/models/font_size_preset.dart';
export 'package:squiggle_flutter/models/stroke_width_preset.dart';

/// Default colors for new canvas features (document content, not UI chrome).
const defaultFeatureStrokeColor = Color(0xFFFFFFFF);
const defaultFeatureFillColor = Color(0xFF000000);
const blackPresetColor = Color(0xFF121418);
const transparentFillColor = Color(0x00000000);
const transparentStrokeColor = Color(0x00000000);

const defaultNewTextFillColor = defaultFeatureStrokeColor;

class StylePreset {
  const StylePreset({
    required this.name,
    required this.strokeColor,
    required this.fillColor,
  });

  /// Shown in the colour swatch tooltip.
  final String name;
  final Color strokeColor;
  final Color fillColor;
}

/// Muted studio palette for dark mode — strokes are bright, fills are deeper.
const darkStylePresets = <StylePreset>[
  StylePreset(
    name: 'None',
    strokeColor: Color(0x00000000),
    fillColor: Color(0x00000000),
  ),
  StylePreset(
    name: 'White',
    strokeColor: Color(0xFFFFFFFF),
    fillColor: Color(0xFFFFFFFF),
  ),
  StylePreset(
    name: 'Red',
    strokeColor: Color(0xFFF07178),
    fillColor: Color(0xFF7A2E36),
  ),
  StylePreset(
    name: 'Orange',
    strokeColor: Color(0xFFF79C65),
    fillColor: Color(0xFF7C4626),
  ),
  StylePreset(
    name: 'Yellow',
    strokeColor: Color(0xFFEBCB8B),
    fillColor: Color(0xFF735E2B),
  ),
  StylePreset(
    name: 'Green',
    strokeColor: Color(0xFF76C893),
    fillColor: Color(0xFF285E3D),
  ),
  StylePreset(
    name: 'Teal',
    strokeColor: Color(0xFF64D2D8),
    fillColor: Color(0xFF225C62),
  ),
  StylePreset(
    name: 'Blue',
    strokeColor: Color(0xFF7AA2F7),
    fillColor: Color(0xFF2A4278),
  ),
  StylePreset(
    name: 'Violet',
    strokeColor: Color(0xFFB48EAD),
    fillColor: Color(0xFF523958),
  ),
  StylePreset(
    name: 'Rose',
    strokeColor: Color(0xFFE87EA1),
    fillColor: Color(0xFF72304A),
  ),
  StylePreset(
    name: 'Slate',
    strokeColor: Color(0xFF9AA4BC),
    fillColor: Color(0xFF3E4456),
  ),
  StylePreset(
    name: 'Black',
    strokeColor: blackPresetColor,
    fillColor: blackPresetColor,
  ),
];

/// Light mode mirrors the dark palette's vivid hues, using the same colors for
/// strokes and fills so both swatch rows stay bright on a light canvas.
const lightStylePresets = <StylePreset>[
  StylePreset(
    name: 'None',
    strokeColor: Color(0x00000000),
    fillColor: Color(0x00000000),
  ),
  StylePreset(
    name: 'Black',
    strokeColor: blackPresetColor,
    fillColor: blackPresetColor,
  ),
  StylePreset(
    name: 'Red',
    strokeColor: Color(0xFFF07178),
    fillColor: Color(0xFFF07178),
  ),
  StylePreset(
    name: 'Orange',
    strokeColor: Color(0xFFF79C65),
    fillColor: Color(0xFFF79C65),
  ),
  StylePreset(
    name: 'Yellow',
    strokeColor: Color(0xFFEBCB8B),
    fillColor: Color(0xFFEBCB8B),
  ),
  StylePreset(
    name: 'Green',
    strokeColor: Color(0xFF76C893),
    fillColor: Color(0xFF76C893),
  ),
  StylePreset(
    name: 'Teal',
    strokeColor: Color(0xFF64D2D8),
    fillColor: Color(0xFF64D2D8),
  ),
  StylePreset(
    name: 'Blue',
    strokeColor: Color(0xFF7AA2F7),
    fillColor: Color(0xFF7AA2F7),
  ),
  StylePreset(
    name: 'Violet',
    strokeColor: Color(0xFFB48EAD),
    fillColor: Color(0xFFB48EAD),
  ),
  StylePreset(
    name: 'Rose',
    strokeColor: Color(0xFFE87EA1),
    fillColor: Color(0xFFE87EA1),
  ),
  StylePreset(
    name: 'Slate',
    strokeColor: Color(0xFF9AA4BC),
    fillColor: Color(0xFF9AA4BC),
  ),
  StylePreset(
    name: 'White',
    strokeColor: Color(0xFFFFFFFF),
    fillColor: Color(0xFFFFFFFF),
  ),
];

/// Default style presets (dark mode).
const stylePresets = darkStylePresets;

List<StylePreset> stylePresetsFor(Brightness brightness) =>
    brightness == Brightness.dark ? darkStylePresets : lightStylePresets;

/// Resolves a stroke color so it stays visible on the target canvas.
Color resolveDocumentStrokeColor(Color color, Brightness brightness) =>
    _resolveDocumentColor(color, brightness, useStroke: true);

/// Resolves a fill color so it stays a body color in the target theme.
Color resolveDocumentFillColor(Color color, Brightness brightness) =>
    _resolveDocumentColor(color, brightness, useStroke: false);

Color _resolveDocumentColor(
  Color color,
  Brightness brightness, {
  required bool useStroke,
}) {
  if (color.a == 0) return color;
  final opaque = color.withValues(alpha: 1);
  // Dark is the canonical palette. A value already used by a dark preset is
  // stored as-is, even when the same value also exists in the light palette.
  if (brightness == Brightness.dark &&
      _hasRoleColor(darkStylePresets, opaque, useStroke)) {
    return color;
  }
  final target = stylePresetsFor(brightness);
  final other = brightness == Brightness.dark
      ? lightStylePresets
      : darkStylePresets;
  for (var i = 1; i < other.length; i++) {
    if (other[i].strokeColor == opaque || other[i].fillColor == opaque) {
      final roleColor = useStroke ? target[i].strokeColor : target[i].fillColor;
      return roleColor.withValues(alpha: color.a);
    }
  }
  return color;
}

bool _hasRoleColor(List<StylePreset> presets, Color color, bool useStroke) =>
    presets.any(
      (preset) => (useStroke ? preset.strokeColor : preset.fillColor) == color,
    );

int? strokePresetIndexForColor(Color color) {
  for (var i = 0; i < stylePresets.length; i++) {
    if (stylePresets[i].strokeColor == color) {
      return i;
    }
  }
  return null;
}

int? fillPresetIndexForColor(Color color) {
  for (var i = 0; i < stylePresets.length; i++) {
    if (stylePresets[i].fillColor == color) {
      return i;
    }
  }
  return null;
}
