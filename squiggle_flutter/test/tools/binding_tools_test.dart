import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/theme/squiggle_colors.dart';
import 'package:squiggle_flutter/tools/create_line_tool.dart';
import 'package:squiggle_flutter/tools/pointer_modifiers.dart';
import 'package:squiggle_flutter/tools/select_tool/rotation_handle_util.dart';
import 'package:squiggle_flutter/tools/select_tool/selection_painter.dart';

import 'select_tool/select_tool_test_harness.dart';

Feature _box(Offset origin) => Feature(
  origin: origin,
  size: const Size(100, 100),
  kind: FeatureKindRectangle(),
);

void main() {
  late SelectToolTestHarness harness;
  late Feature left;
  late Feature right;

  setUp(() {
    left = _box(Offset.zero);
    right = _box(const Offset(300, 0));
    harness = SelectToolTestHarness(
      context: EditorContext(document: Document.fromFeatures([left, right])),
    );
  });

  EditorContext context() => harness.context;

  Feature drawLine(Offset from, Offset to, {bool command = false}) {
    context().setTool(CreateLineTool());
    harness
      ..pointerDown(from, command: command)
      ..pointerMove(to, command: command)
      ..pointerUp(to, command: command);
    return context().document.nodes.last as Feature;
  }

  FeatureKindPolyline kindOf(Feature line) => line.kind as FeatureKindPolyline;

  List<Offset> resolved(Feature line) => kindOf(line).vertices(line);

  group('creating lines', () {
    test('ends drawn over shapes bind to them', () {
      final line = drawLine(const Offset(50, 50), const Offset(350, 50));
      expect(kindOf(line).startBinding?.targetId, left.id);
      expect(kindOf(line).endBinding?.targetId, right.id);
      expect(resolved(line), [const Offset(100, 50), const Offset(300, 50)]);
    });

    test('Ctrl or Cmd places ends freely', () {
      final line = drawLine(
        const Offset(50, 50),
        const Offset(350, 50),
        command: true,
      );
      expect(line.references, isEmpty);
      expect(resolved(line).last, const Offset(350, 50));
    });

    test('both ends never bind to the same shape', () {
      final line = drawLine(const Offset(20, 50), const Offset(80, 50));
      expect(kindOf(line).startBinding?.targetId, left.id);
      expect(kindOf(line).endBinding, isNull);
    });

    test('ends bind to the shape under the pointer, not its group', () {
      final group = context().document.addGroup(Group());
      right.groupId = group.id;
      left.groupId = group.id;
      final line = drawLine(const Offset(200, 300), const Offset(350, 50));
      expect(line.references, [right.id]);
    });

    test('hovering repaints only when the shape to attach to changes', () {
      context().setTool(CreateLineTool());
      var repaints = 0;
      context().addListener(() => repaints++);
      void hover(Offset point) => context().tool.onPointerHover(
        context(),
        point,
        harness.camera,
        modifiers: PointerModifiers.none,
      );

      hover(const Offset(200, 300));
      expect(repaints, 0);
      hover(const Offset(50, 50));
      hover(const Offset(60, 50));
      expect(repaints, 1);
      hover(const Offset(200, 300));
      expect(repaints, 2);
    });

    test('closing a shape does not bind the points over other shapes', () {
      context().setTool(CreateLineTool());
      for (final point in const [
        Offset(50, 50),
        Offset(350, 50),
        Offset(200, 300),
        Offset(50, 50),
      ]) {
        harness
          ..pointerDown(point)
          ..pointerUp(point);
      }
      final shape = context().document.nodes.last as Feature;
      expect(kindOf(shape).isClosed, isTrue);
      expect(shape.references, isEmpty);
      expect(resolved(shape).first, const Offset(50, 50));
    });

    test('lines are not bind targets', () {
      final first = drawLine(const Offset(500, 0), const Offset(500, 300));
      final second = drawLine(const Offset(400, 150), const Offset(500, 150));
      expect(first.references, isEmpty);
      expect(second.references, isEmpty);
    });
  });

  group('editing bound lines', () {
    late Feature line;

    List<int> handleFills() {
      final canvas = _HandleCanvas();
      SelectionPainter.paintSelectedPolylineHandles(
        canvas,
        harness.camera,
        ResolvedSelection.of(context()),
      );
      return canvas.fills;
    }

    setUp(() {
      line = drawLine(const Offset(50, 50), const Offset(350, 50));
      harness.click(const Offset(200, 50));
      expect(context().selection.selectedNodeIds, [line.id]);
    });

    test('handles show which ends are attached', () {
      final accent = SquiggleColors.accent.toARGB32();
      expect(handleFills(), [accent, accent]);

      context().history.run(
        'Delete',
        (transaction) => transaction.removeAll([right.id]),
      );
      expect(handleFills(), [accent, SquiggleColors.base.toARGB32()]);
    });

    test('moving the line alone detaches it where it was', () {
      harness
        ..pointerDown(const Offset(200, 50))
        ..pointerMove(const Offset(200, 250))
        ..pointerUp(const Offset(200, 250));
      expect(line.references, isEmpty);
      expect(resolved(line), [const Offset(100, 250), const Offset(300, 250)]);

      context().undo();
      final restored = context().document.featureById(line.id)!;
      expect(restored.references, hasLength(2));
    });

    test('Alt mid-drag duplicates and leaves the original bound', () {
      harness
        ..pointerDown(const Offset(200, 50))
        ..pointerMove(const Offset(200, 150))
        ..pointerMove(const Offset(200, 250), alt: true)
        ..pointerUp(const Offset(200, 250), alt: true);
      expect(line.references, hasLength(2));
      final copy = context().document.nodes.last as Feature;
      expect(copy.id, isNot(line.id));
      expect(resolved(line), [const Offset(100, 50), const Offset(300, 50)]);
      expect(resolved(copy), [const Offset(100, 250), const Offset(300, 250)]);
      expect(copy.references, isEmpty);
    });

    test('moving the line with its targets keeps it bound', () {
      context().selection.setSelection([left.id, line.id, right.id]);
      harness
        ..pointerDown(const Offset(200, 50))
        ..pointerMove(const Offset(200, 250))
        ..pointerUp(const Offset(200, 250));
      expect(line.references, hasLength(2));
      expect(resolved(line), [const Offset(100, 250), const Offset(300, 250)]);
    });

    test('dragging an end off its shape unbinds it, onto one binds it', () {
      harness
        ..pointerDown(const Offset(300, 50))
        ..pointerMove(const Offset(600, 50))
        ..pointerUp(const Offset(600, 50));
      expect(kindOf(line).endBinding, isNull);
      expect(resolved(line).last, const Offset(600, 50));

      harness
        ..pointerDown(const Offset(600, 50))
        ..pointerMove(const Offset(330, 30))
        ..pointerUp(const Offset(330, 30));
      expect(kindOf(line).endBinding?.targetId, right.id);
      expect(resolved(line).last, const Offset(300, 50));
    });

    test('Ctrl or Cmd drops a dragged end without binding', () {
      harness
        ..pointerDown(const Offset(300, 50))
        ..pointerMove(const Offset(330, 30), command: true)
        ..pointerUp(const Offset(330, 30), command: true);
      expect(kindOf(line).endBinding, isNull);
      expect(resolved(line).last, const Offset(330, 30));
    });

    test('dragging an end onto the other end\'s shape does not bind', () {
      harness
        ..pointerDown(const Offset(300, 50))
        ..pointerMove(const Offset(30, 30))
        ..pointerUp(const Offset(30, 30));
      expect(kindOf(line).endBinding, isNull);
    });

    test('handles grab bound ends where they resolve', () {
      context().history.run(
        'Move',
        (transaction) => transaction.update(
          right,
          (node) => node.origin = const Offset(300, 300),
        ),
      );
      harness
        ..pointerDown(resolved(line).last)
        ..pointerMove(const Offset(700, 700))
        ..pointerUp(const Offset(700, 700));
      expect(kindOf(line).endBinding, isNull);
      expect(resolved(line).last, const Offset(700, 700));
    });
  });

  group('dragging', () {
    late Feature line;

    setUp(() {
      line = drawLine(const Offset(50, 50), const Offset(350, 50));
      context().selection.clearSelection();
    });

    test('a target takes the line end along while the drag is live', () {
      harness
        ..pointerDown(const Offset(350, 20))
        ..pointerMove(const Offset(450, 20));
      expect(resolved(line).last, const Offset(400, 50));
      harness.pointerMove(const Offset(550, 20));
      expect(resolved(line).last, const Offset(500, 50));

      harness.keyDown(LogicalKeyboardKey.escape);
      expect(resolved(line), [const Offset(100, 50), const Offset(300, 50)]);
      expect(context().history.isActive, isFalse);
    });

    test('a group with the line keeps it bound to a shape outside', () {
      final document = context().document;
      final group = document.addGroup(Group());
      left.groupId = group.id;
      line.groupId = group.id;
      harness
        ..pointerDown(const Offset(20, 20))
        ..pointerMove(const Offset(20, 220))
        ..pointerMove(const Offset(20, 20))
        ..pointerMove(const Offset(-80, 20))
        ..pointerUp(const Offset(-80, 20));
      expect(left.origin, const Offset(-100, 0));
      expect(line.references, [left.id, right.id]);
      expect(resolved(line), [const Offset(0, 50), const Offset(300, 50)]);
    });

    test('turning the line alone detaches it', () {
      context().selection.setSelection([line.id]);
      final frame = line.frame();
      final handle = RotationHandleUtil.position(frame, harness.camera);
      harness
        ..pointerDown(handle)
        ..pointerMove(frame.center + const Offset(500, 0))
        ..pointerUp(frame.center + const Offset(500, 0));
      expect(line.references, isEmpty);
      expect(line.rotation, closeTo(1.5708, 0.001));

      context().undo();
      expect(line.references, hasLength(2));
      expect(line.rotation, 0);
    });
  });
}

/// Records the fill colour (as ARGB) of each vertex handle painted.
class _HandleCanvas implements Canvas {
  final fills = <int>[];

  @override
  void drawCircle(Offset center, double radius, Paint paint) {
    if (paint.style == PaintingStyle.fill) fills.add(paint.color.toARGB32());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
