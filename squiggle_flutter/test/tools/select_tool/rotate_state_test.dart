import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/tools/editor_cursor.dart';
import 'package:squiggle_flutter/tools/select_tool/helpers.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/rotation_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

import 'select_tool_test_harness.dart';

void main() {
  const quarterTurn = math.pi / 2;

  group('RotateState', () {
    late SelectToolTestHarness harness;
    late Feature first;

    setUp(() {
      harness = SelectToolTestHarness();
      first = harness.context.document.nodes.first as Feature;
      harness.context.selection.selectNode(first.id);
    });

    Offset handleOf(Feature feature) =>
        RotationHandleUtil.position(feature.frame(), harness.camera);

    test('dragging the handle a quarter turn rotates clockwise', () {
      final down = handleOf(first);

      harness.pointerDown(down);
      harness.pointerMove(first.center() + const Offset(120, 0));
      harness.pointerUp(first.center() + const Offset(120, 0));

      expect(first.rotation, closeTo(quarterTurn, 1e-9));
      expect(first.center(), const Offset(50, 50));
    });

    test('shift snaps to 15 degree steps', () {
      harness.pointerDown(handleOf(first));
      final angle = 20 * math.pi / 180;
      final target =
          first.center() + Offset(math.sin(angle), -math.cos(angle)) * 120;

      harness.pointerMove(target, shift: true);

      expect(first.rotation, closeTo(15 * math.pi / 180, 1e-9));
    });

    test('works at other zoom levels and camera positions', () {
      final camera = harness.context.camera
        ..zoom = 2.5
        ..location = const Offset(-300, 120);

      harness.pointerDown(RotationHandleUtil.position(first.frame(), camera));
      harness.pointerMove(first.center() + const Offset(-90, 0));

      expect(first.rotation, closeTo(-quarterTurn, 1e-9));
    });

    test('the handle follows the rotation', () {
      first.rotation = quarterTurn;

      final handle = handleOf(first);

      expect(handle.dx, greaterThan(first.center().dx));
      expect(handle.dy, closeTo(first.center().dy, 1e-9));
    });

    test('one undo entry restores the old rotation', () {
      harness.pointerDown(handleOf(first));
      harness.pointerMove(first.center() + const Offset(120, 0));
      harness.pointerUp(first.center() + const Offset(120, 0));

      harness.context.history.undo();
      expect(first.rotation, 0);
      harness.context.history.redo();
      expect(first.rotation, closeTo(quarterTurn, 1e-9));
    });

    test('rotating several nodes turns them about the selection center', () {
      final second = harness.context.document.nodes.last as Feature;
      harness.context.selection.setSelection([first.id, second.id]);
      final frame = harness.context.document.nodes
          .map((node) => node.worldBounds())
          .reduce((a, b) => a.expandToInclude(b));
      final pivot = frame.center;
      final handle = RotationHandleUtil.position(
        Node.frameOf([first, second]),
        harness.camera,
      );

      harness.pointerDown(handle);
      harness.pointerMove(pivot + const Offset(300, 0));

      expect(first.rotation, closeTo(quarterTurn, 1e-9));
      expect(second.rotation, closeTo(quarterTurn, 1e-9));
      expect(first.center().dx, closeTo(pivot.dx, 1e-9));
      expect(second.center().dx, closeTo(pivot.dx, 1e-9));
    });
  });

  group('resizing a rotated node', () {
    test('resize cursors turn with the node', () {
      expect(
        cursorForResizeHandle(
          SelectionResizeHandle.right,
          rotation: math.pi / 2,
        ),
        EditorCursor.resizeDown,
      );
      expect(
        cursorForResizeHandle(
          SelectionResizeHandle.topLeft,
          rotation: -math.pi / 4,
        ),
        EditorCursor.resizeLeft,
      );
    });

    test('keeps the opposite edge fixed on screen', () {
      final harness = SelectToolTestHarness();
      final feature = harness.context.document.nodes.first as Feature;
      feature
        ..size = const Size(100, 40)
        ..rotation = math.pi / 6;
      harness.context.selection.selectNode(feature.id);
      final anchor = feature.frame().toWorld(feature.bounds().centerLeft);
      final handle = ResizeHandleUtil.getResizeHandles(
        [feature],
        harness.camera,
      ).firstWhere((handle) => handle.handle == SelectionResizeHandle.right);
      // Grab the handle where it is drawn, which is turned with the node.
      final down = feature.frame().toWorld(
        harness.camera.screenToWorld(handle.geometry.center),
      );

      harness.pointerDown(down);
      harness.pointerMove(
        down + Offset(math.cos(math.pi / 6), math.sin(math.pi / 6)) * 50,
      );
      harness.pointerUp(down);

      expect(feature.bounds().width, closeTo(150, 1e-6));
      expect(feature.rotation, closeTo(math.pi / 6, 1e-9));
      final after = feature.frame().toWorld(feature.bounds().centerLeft);
      expect(after.dx, closeTo(anchor.dx, 1e-6));
      expect(after.dy, closeTo(anchor.dy, 1e-6));
    });
  });
}
