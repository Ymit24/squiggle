import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/text_alignment.dart';

void main() {
  group('textOriginInBounds', () {
    const bounds = Rect.fromLTWH(10, 20, 100, 80);

    test('center alignment offsets vertically', () {
      expect(
        textOriginInBounds(
          bounds: bounds,
          textHeight: 24,
          verticalAlignment: TextVerticalAlignment.center,
        ),
        const Offset(10, 48),
      );
    });
  });
}
