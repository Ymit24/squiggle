import 'package:flutter/widgets.dart';

export 'package:squiggle_flutter/models/font_size_preset.dart';
export 'package:squiggle_flutter/models/stroke_width_preset.dart';

/// Default colors for new canvas features (document content, not UI chrome).
const defaultFeatureStrokeColor = Color(0xFFFFFFFF);
const defaultFeatureFillColor = Color(0xFF000000);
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
    fillColor: Color(0xFFD8DCE6),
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
];

/// Muted studio palette for light mode — strokes are deep, fills are soft tints.
const lightStylePresets = <StylePreset>[
  StylePreset(
    name: 'None',
    strokeColor: Color(0x00000000),
    fillColor: Color(0x00000000),
  ),
  StylePreset(
    name: 'Black',
    strokeColor: Color(0xFF141414),
    fillColor: Color(0xFF2E323C),
  ),
  StylePreset(
    name: 'Red',
    strokeColor: Color(0xFFC03945),
    fillColor: Color(0xFFF5C6CA),
  ),
  StylePreset(
    name: 'Orange',
    strokeColor: Color(0xFFC66328),
    fillColor: Color(0xFFF6D5BE),
  ),
  StylePreset(
    name: 'Yellow',
    strokeColor: Color(0xFF9E7B22),
    fillColor: Color(0xFFF2E2B4),
  ),
  StylePreset(
    name: 'Green',
    strokeColor: Color(0xFF2B7A4B),
    fillColor: Color(0xFFBFE6CE),
  ),
  StylePreset(
    name: 'Teal',
    strokeColor: Color(0xFF217A82),
    fillColor: Color(0xFFB8E6EA),
  ),
  StylePreset(
    name: 'Blue',
    strokeColor: Color(0xFF345BB0),
    fillColor: Color(0xFFC2D4F8),
  ),
  StylePreset(
    name: 'Violet',
    strokeColor: Color(0xFF734B7A),
    fillColor: Color(0xFFE0CBE4),
  ),
  StylePreset(
    name: 'Rose',
    strokeColor: Color(0xFFB8426B),
    fillColor: Color(0xFFF2C4D4),
  ),
  StylePreset(
    name: 'Slate',
    strokeColor: Color(0xFF4E566E),
    fillColor: Color(0xFFD0D6E4),
  ),
];

/// Default style presets (dark mode).
const stylePresets = darkStylePresets;

List<StylePreset> stylePresetsFor(Brightness brightness) =>
    brightness == Brightness.dark ? darkStylePresets : lightStylePresets;

/// Resolves [color] to the equivalent color in [brightness] when it matches a
/// preset from the opposite brightness palette, preserving alpha.
Color resolveDocumentColor(Color color, Brightness brightness) {
  if (color.a == 0) return color;
  final target = stylePresetsFor(brightness);
  final other = brightness == Brightness.dark
      ? lightStylePresets
      : darkStylePresets;
  final opaque = color.withValues(alpha: 1);
  for (var i = 1; i < other.length; i++) {
    if (other[i].strokeColor == opaque) {
      return target[i].strokeColor.withValues(alpha: color.a);
    }
    if (other[i].fillColor == opaque) {
      return target[i].fillColor.withValues(alpha: color.a);
    }
  }
  return color;
}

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
