import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/text_feature_placement.dart';
import 'package:squiggle_flutter/tools/select_tool/resize_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_resize_handle.dart';

import 'select_tool_test_harness.dart';

void main() {
  group('ResizeState', () {
    late SelectToolTestHarness harness;

    setUp(() => harness = SelectToolTestHarness());

    test('dragging every handle past the opposite edge flips the bounds', () {
      final cases = <SelectionResizeHandle, (Offset, Rect)>{
        SelectionResizeHandle.topLeft: (
          const Offset(150, 150),
          const Rect.fromLTWH(100, 100, 50, 50),
        ),
        SelectionResizeHandle.top: (
          const Offset(0, 150),
          const Rect.fromLTWH(0, 100, 100, 50),
        ),
        SelectionResizeHandle.topRight: (
          const Offset(-150, 150),
          const Rect.fromLTWH(-50, 100, 50, 50),
        ),
        SelectionResizeHandle.right: (
          const Offset(-150, 0),
          const Rect.fromLTWH(-50, 0, 50, 100),
        ),
        SelectionResizeHandle.bottomRight: (
          const Offset(-150, -150),
          const Rect.fromLTWH(-50, -50, 50, 50),
        ),
        SelectionResizeHandle.bottom: (
          const Offset(0, -150),
          const Rect.fromLTWH(0, -50, 100, 50),
        ),
        SelectionResizeHandle.bottomLeft: (
          const Offset(150, -150),
          const Rect.fromLTWH(100, -50, 50, 50),
        ),
        SelectionResizeHandle.left: (
          const Offset(150, 0),
          const Rect.fromLTWH(100, 0, 50, 100),
        ),
      };

      for (final entry in cases.entries) {
        final current = SelectToolTestHarness();
        final feature = current.context.document.nodes.first as Feature;
        current.context.selection.selectNode(feature.id);
        final handle = ResizeHandleUtil.getResizeHandles([
          feature,
        ], current.camera).firstWhere((handle) => handle.handle == entry.key);
        final down = handle.geometry.center;
        final up = down + entry.value.$1;

        current.pointerDown(down);
        current.pointerMove(up);
        current.pointerUp(up);

        expect(feature.bounds(), entry.value.$2, reason: '${entry.key}');
        expect(feature.size.width, greaterThanOrEqualTo(0));
        expect(feature.size.height, greaterThanOrEqualTo(0));
      }
    });

    test('shift-resizing past an edge keeps the opposite edge fixed', () {
      for (final (handleType, delta, expected) in [
        (
          SelectionResizeHandle.top,
          const Offset(0, 150),
          const Rect.fromLTWH(25, 100, 50, 50),
        ),
        (
          SelectionResizeHandle.right,
          const Offset(-150, 0),
          const Rect.fromLTWH(-50, 25, 50, 50),
        ),
        (
          SelectionResizeHandle.bottom,
          const Offset(0, -150),
          const Rect.fromLTWH(25, -50, 50, 50),
        ),
        (
          SelectionResizeHandle.left,
          const Offset(150, 0),
          const Rect.fromLTWH(100, 25, 50, 50),
        ),
      ]) {
        final current = SelectToolTestHarness();
        final feature = current.context.document.nodes.first as Feature;
        current.context.selection.selectNode(feature.id);
        final handle = ResizeHandleUtil.getResizeHandles([
          feature,
        ], current.camera).firstWhere((handle) => handle.handle == handleType);
        final down = handle.geometry.center;
        final up = down + delta;

        current.pointerDown(down, shift: true);
        current.pointerMove(up, shift: true);
        current.pointerUp(up, shift: true);

        expect(feature.bounds(), expected, reason: '$handleType');
      }
    });

    test('crossing a corner keeps nested group geometry positive', () {
      final document = harness.context.document;
      document.removeAll(document.nodes.map((node) => node.id).toList());
      // outer { nested { two squares }, square }, all stacked in one place.
      final outer = document.addGroup(Group());
      final nested = document.addGroup(Group(groupId: outer.id));
      final features = [
        for (final groupId in [nested.id, nested.id, outer.id])
          document.addNode(
            Feature(
              origin: const Offset(100, 200),
              size: const Size(100, 100),
              groupId: groupId,
              kind: FeatureKindRectangle(),
            ),
          ),
      ];
      harness.context.selection.selectNode(outer.id);
      final handle = ResizeHandleUtil.getResizeHandles(features, harness.camera)
          .firstWhere(
            (handle) => handle.handle == SelectionResizeHandle.bottomRight,
          );
      final down = handle.geometry.center;
      final up = down - const Offset(150, 150);

      harness.pointerDown(down);
      harness.pointerMove(up);
      harness.pointerUp(up);

      const expected = Rect.fromLTWH(50, 150, 50, 50);
      expect(document.boundsOf(outer.id), expected);
      expect(document.boundsOf(nested.id), expected);
      for (final feature in features) {
        expect(feature.bounds(), expected);
        expect(feature.size, const Size(50, 50));
      }
    });

    test('group drag scales children and restores them through undo/redo', () {
      final document = harness.context.document;
      final children = document.nodes.toList();
      final group = document.addGroup(Group());
      for (final child in children) {
        child
          ..groupId = group.id
          ..origin += const Offset(100, 200);
      }
      harness.context.selection.selectNode(group.id);
      final before = document.toDataModel().nodes;
      final down = harness.cornerHitWorldPoint(document.boundsOf(group.id));
      final up = down + const Offset(300, 100);

      harness.pointerDown(down);
      harness.pointerMove(down);
      expect(document.toDataModel().nodes, before);
      harness.pointerMove(up);
      harness.pointerUp(up);

      expect(
        document.boundsOf(group.id),
        const Rect.fromLTWH(100, 200, 600, 200),
      );
      expect(children.first.bounds(), const Rect.fromLTWH(100, 200, 200, 200));
      expect(children.last.bounds(), const Rect.fromLTWH(500, 200, 200, 200));
      final after = document.toDataModel().nodes;
      harness.context.history.undo();
      expect(document.toDataModel().nodes, before);
      expect(harness.context.history.canUndo, isFalse);
      harness.context.history.redo();
      expect(document.toDataModel().nodes, after);
    });

    test('resize hit area keeps the same screen padding at any zoom', () {
      final feature = harness.context.document.nodes.first as Feature;
      harness.context.selection.selectNode(feature.id);

      for (final zoom in [1.0, 2.0]) {
        harness.camera.zoom = zoom;
        final screenBounds = harness.camera.worldToScreenBounds(
          feature.bounds(),
        );
        final hitPoint = harness.camera.screenToWorld(
          Offset(screenBounds.right + 16, screenBounds.center.dy),
        );

        expect(
          ResizeHandleUtil.hitTest([feature], hitPoint, harness.camera)?.handle,
          SelectionResizeHandle.right,
          reason: 'zoom $zoom',
        );
      }
    });

    test('does not snap on first move when corner grab is off-center', () {
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final bounds = feature.bounds();
      final down = harness.cornerHitWorldPoint(bounds);

      harness.pointerDown(down);
      harness.pointerMove(down);

      expect(feature.bounds(), bounds);
    });

    test('resizes a single selection from the bottom-right corner', () {
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final bounds = feature.bounds();
      final down = harness.cornerHitWorldPoint(bounds);
      final grabOffset = down - bounds.bottomRight;

      harness.pointerDown(down);
      harness.pointerMove(const Offset(150, 150) + grabOffset);
      harness.pointerUp(const Offset(150, 150) + grabOffset);

      expect(feature.bounds(), const Rect.fromLTWH(0, 0, 150, 150));
    });

    test('commits one undo entry for a resize drag', () {
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final bounds = feature.bounds();
      final down = harness.cornerHitWorldPoint(bounds);
      final grabOffset = down - bounds.bottomRight;

      harness.pointerDown(down);
      harness.pointerMove(const Offset(120, 120) + grabOffset);
      harness.pointerMove(const Offset(160, 160) + grabOffset);

      expect(feature.size, const Size(160, 160));
      expect(harness.context.history.canUndo, isFalse);

      harness.pointerUp(const Offset(160, 160) + grabOffset);
      harness.context.history.undo();
      expect(feature.bounds(), bounds);
    });

    test('alt-resize from a corner is symmetric around the center', () {
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final bounds = feature.bounds();
      final down = harness.cornerHitWorldPoint(bounds);
      final grabOffset = down - bounds.bottomRight;

      harness.pointerDown(down, alt: true);
      harness.pointerMove(const Offset(150, 150) + grabOffset, alt: true);
      harness.pointerUp(const Offset(150, 150) + grabOffset, alt: true);

      expect(feature.bounds().center, bounds.center);
      expect(feature.size, const Size(200, 200));
    });

    test('shift-resize from a corner locks the aspect ratio', () {
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final bounds = feature.bounds();
      final down = harness.cornerHitWorldPoint(bounds);
      final grabOffset = down - bounds.bottomRight;

      harness.pointerDown(down);
      harness.pointerMove(const Offset(200, 100) + grabOffset, shift: true);
      harness.pointerUp(const Offset(200, 100) + grabOffset, shift: true);

      expect(feature.size.width, closeTo(200, 0.001));
      expect(feature.size.height, closeTo(200, 0.001));
    });

    test('alt-resize from an edge expands around the center', () {
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final bounds = feature.bounds();
      final down = harness.edgeHitWorldPoint(bounds, SelectionEdge.top);
      final grabOffset = down - bounds.topLeft;

      harness.pointerDown(down, alt: true);
      harness.pointerMove(const Offset(50, -50) + grabOffset, alt: true);
      harness.pointerUp(const Offset(50, -50) + grabOffset, alt: true);

      expect(feature.bounds().center, bounds.center);
      expect(feature.size, const Size(100, 200));
    });

    test('resizes a multi selection as if grouped without grouping it', () {
      final features = harness.context.document.nodes.cast<Feature>();
      harness.context.selection.setSelection(
        features.map((feature) => feature.id).toList(),
      );
      final union = Node.boundsOf(features);
      final down = harness.cornerHitWorldPoint(union);
      final grabOffset = down - union.bottomRight;

      harness.pointerDown(down);
      harness.pointerMove(
        union.bottomRight + const Offset(150, 100) + grabOffset,
      );
      harness.pointerUp(
        union.bottomRight + const Offset(150, 100) + grabOffset,
      );

      // Union grew from 300x100 to 450x200, so each node scales 1.5x wide
      // and 2x tall while keeping its place in the selection.
      expect(features.first.bounds(), const Rect.fromLTWH(0, 0, 150, 200));
      expect(features.last.bounds(), const Rect.fromLTWH(300, 0, 150, 200));
      expect(harness.context.document.nodes.length, 2);
      for (final feature in features) {
        expect(feature.groupId, isNull);
      }
    });

    test('a rotated member locks the selection aspect ratio', () {
      final features = harness.context.document.nodes.cast<Feature>().toList();
      features.first.rotation = math.pi / 4;
      harness.context.selection.setSelection(
        features.map((feature) => feature.id).toList(),
      );
      final union = Node.boundsOf(features);
      final down = harness.cornerHitWorldPoint(union);
      final grabOffset = down - union.bottomRight;

      // An uneven drag: wider by 150, taller by only 10.
      final up = union.bottomRight + const Offset(150, 10) + grabOffset;
      harness.pointerDown(down);
      harness.pointerMove(up);
      harness.pointerUp(up);

      final resized = Node.boundsOf(features);
      expect(
        resized.width / resized.height,
        closeTo(union.width / union.height, 1e-6),
      );
      expect(resized.width, greaterThan(union.width));
      expect(features.first.rotation, closeTo(math.pi / 4, 1e-9));
      for (final feature in features) {
        expect(feature.size.width, closeTo(feature.size.height, 1e-6));
      }
    });

    test('corner resize scales the text font with the drag', () {
      harness.context = _textContext(contents: 'Line one\nLine two');
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final initialFontSize = (feature.kind as FeatureKindText).fontSize;
      final bounds = feature.bounds();
      final down = harness.cornerHitWorldPoint(bounds);
      final grabOffset = down - bounds.bottomRight;
      final target =
          bounds.topLeft + Offset(bounds.width * 2, bounds.height * 2);

      harness.pointerDown(down);
      harness.pointerMove(target + grabOffset);
      harness.pointerUp(target + grabOffset);

      final text = feature.kind as FeatureKindText;
      expect(text.fontSize, closeTo(initialFontSize * 2, 1e-6));
      expect(text.sizing, TextSizing.auto);
      expect(feature.origin, bounds.topLeft);
    });

    test('right edge resize wraps the text without scaling it', () {
      harness.context = _textContext(contents: 'one two three four five six');
      final feature = (harness.context.document.nodes.first as Feature);
      harness.context.selection.selectNode(feature.id);
      final initialFontSize = (feature.kind as FeatureKindText).fontSize;
      final bounds = feature.bounds();
      final down = harness.edgeHitWorldPoint(bounds, SelectionEdge.right);
      final grabOffset = down - bounds.centerRight;
      final target = Offset(bounds.left + 150, bounds.center.dy);

      harness.pointerDown(down);
      harness.pointerMove(target + grabOffset);
      harness.pointerUp(target + grabOffset);

      final text = feature.kind as FeatureKindText;
      expect(text.sizing, TextSizing.fixedWidth);
      expect(text.fontSize, initialFontSize);
      expect(feature.width, 150);
      expect(feature.height, greaterThan(bounds.height));
    });

    test('resizing a group with text does not depend on the drag path', () {
      final document = harness.context.document;
      document.removeAll(document.nodes.map((node) => node.id).toList());
      final group = document.addGroup(Group());
      final text = document.addNode(
        newTextFeatureAt(const Offset(110, 110), 'Group me')
          ..groupId = group.id,
      );
      harness.context.selection.selectNode(group.id);
      final start = document.boundsOf(group.id);
      final down = harness.cornerHitWorldPoint(start);
      final end = down + const Offset(60, 30);

      harness.pointerDown(down);
      for (final detour in [const Offset(400, 300), const Offset(-30, 5)]) {
        harness.pointerMove(down + detour);
      }
      harness.pointerMove(end);
      harness.pointerUp(end);
      final direct = document.boundsOf(group.id);
      final fontAfterDetour =
          ((document.requireNodeById(text.id) as Feature).kind
                  as FeatureKindText)
              .fontSize;

      harness.context.history.undo();
      harness.pointerDown(down);
      harness.pointerMove(end);
      harness.pointerUp(end);

      expect(document.boundsOf(group.id), direct);
      expect(
        ((document.requireNodeById(text.id) as Feature).kind as FeatureKindText)
            .fontSize,
        fontAfterDetour,
      );
    });

    test('text has no top or bottom resize handles', () {
      harness.context = _textContext(contents: 'hello');
      final feature = (harness.context.document.nodes.first as Feature);
      final handles = ResizeHandleUtil.getResizeHandles([
        feature,
      ], harness.camera).map((handle) => handle.handle);

      expect(handles, isNot(contains(SelectionResizeHandle.top)));
      expect(handles, isNot(contains(SelectionResizeHandle.bottom)));
      expect(handles, contains(SelectionResizeHandle.left));
    });
  });
}

EditorContext _textContext({required String contents}) => EditorContext(
  document: Document.fromFeatures([newTextFeatureAt(Offset.zero, contents)]),
);
