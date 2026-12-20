import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/bloc/notifier_stream.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

import 'select_tool_test_harness.dart';

void main() {
  group('BoxSelectionState', () {
    late SelectToolTestHarness harness;

    setUp(() => harness = SelectToolTestHarness());

    test('selects nodes intersecting the marquee', () {
      harness.pointerDown(const Offset(-20, -20));
      harness.pointerMove(const Offset(120, 120));
      harness.pointerUp(const Offset(120, 120));

      expect(harness.context.selection.selectedNodeIds, [
        harness.context.document.nodes.first.id,
      ]);
    });

    test('shift-marquee adds to the existing selection', () {
      final features = harness.context.document.nodes;
      harness.context.selection.selectNode(features.first.id);

      harness.pointerDown(const Offset(180, -20), shift: true);
      harness.pointerMove(const Offset(320, 120), shift: true);
      harness.pointerUp(const Offset(320, 120), shift: true);

      expect(harness.context.selection.selectedNodeIds, [
        features.first.id,
        features.last.id,
      ]);
    });

    test('a marquee that selects nothing leaves the entered group', () {
      final document = harness.context.document;
      final group = document.addGroup(Group());
      for (final node in document.nodes) {
        node.groupId = group.id;
      }
      harness.context.selection
        ..enterGroup(group.id)
        ..setSelection([document.nodes.first.id]);

      harness.pointerDown(const Offset(500, 500));
      harness.pointerMove(const Offset(600, 600));
      harness.pointerUp(const Offset(600, 600));

      expect(harness.context.selection.isEmpty, isTrue);
      expect(harness.context.selection.enteredGroupId, isNull);
    });

    test('notifies the tool while marquee selecting', () async {
      final repaints = <void>[];
      final subscription = notifierChangesStream(harness.context.tool)
          .listen((_) => repaints.add(null));

      harness.pointerDown(const Offset(500, 500));
      harness.pointerMove(const Offset(600, 600));
      await Future<void>.delayed(Duration.zero);

      expect(repaints, isNotEmpty);
      expect(harness.context.tool.activeTool, isA<SelectTool>());
      await subscription.cancel();
    });
  });
}
