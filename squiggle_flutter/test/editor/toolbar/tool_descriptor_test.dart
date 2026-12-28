import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/toolbar/tool_descriptor.dart';

void main() {
  test('each descriptor matches the tool it creates and no other', () {
    for (final descriptor in toolDescriptors) {
      final tool = descriptor.create();
      expect(
        [
          for (final other in toolDescriptors)
            if (other.matches(tool)) other.name,
        ],
        [descriptor.name],
      );
    }
  });

  test('no two tools share a key', () {
    final keys = [for (final tool in toolDescriptors) ...tool.keys];
    expect(keys.toSet(), hasLength(keys.length));
  });

  test('each tool has one way to be drawn', () {
    for (final tool in toolDescriptors) {
      final looks = [tool.icon, tool.iconAsset, tool.glyph].nonNulls;
      expect(looks, hasLength(1), reason: tool.name);
    }
  });
}
