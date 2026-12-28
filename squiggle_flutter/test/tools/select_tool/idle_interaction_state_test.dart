import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/text_edit_model.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';

import 'select_tool_test_harness.dart';

void main() {
  group('IdleInteractionState', () {
    late SelectToolTestHarness harness;

    setUp(() => harness = SelectToolTestHarness());

    for (final testCase in <({String name, FeatureKind kind})>[
      (
        name: 'text',
        kind: FeatureKindText(
          'hello world',
          strokeColor: const Color(0xFFFFFFFF),
        ),
      ),
      (name: 'rectangle', kind: FeatureKindRectangle(label: 'hello world')),
      (name: 'circle', kind: FeatureKindCircle(label: 'hello world')),
    ]) {
      test('double-clicking ${testCase.name} starts a label edit session', () {
        harness.context = _labelContext(testCase.kind);
        final feature = harness.context.document.nodes.first;
        final sessions = _recordSessions(harness.context.textEdit);

        harness.doubleClick(const Offset(50, 24));

        expect(harness.context.selection.selectedNodeIds, [feature.id]);
        expect(sessions, hasLength(1));
        final session = sessions.single as EditTextEditSession;
        expect(session.featureId, feature.id);
        expect(session.initialContents, 'hello world');
        expect(
          session.layout.bounds,
          ((feature as Feature).kind as LabelCapable)
              .labelLayout(feature)
              .bounds,
        );
      });
    }

    test('double-clicking a non-label node does not start text editing', () {
      harness.context = SelectToolTestHarness.polylineContext();
      final sessions = _recordSessions(harness.context.textEdit);

      harness.doubleClick(const Offset(50, 50));

      expect(sessions, isEmpty);
    });

    test('double-clicking the canvas starts a create text edit session', () {
      const click = Offset(150, 75);
      harness.camera
        ..location = const Offset(25, 15)
        ..zoom = 2;

      harness.doubleClick(click);

      final session = harness.context.textEdit.session as CreateTextEditSession;
      expect(session.draft.origin, click);
      expect(session.initialContents, isEmpty);
      expect(session.layout.bounds.topLeft, click);
      expect(session.layout.bounds.width, lessThan(30));
    });

    for (final key in [
      LogicalKeyboardKey.delete,
      LogicalKeyboardKey.backspace,
    ]) {
      test('${key.keyLabel} deletes selected nodes as one undo entry', () {
        final feature = harness.context.document.nodes.first;
        harness.context.selection.selectNode(feature.id);
        final missingSelectedIds = <int>[];
        harness.context.addListener(() {
          for (final id in harness.context.selection.selectedNodeIds) {
            if (harness.context.document.nodeById(id) == null) {
              missingSelectedIds.add(id.value);
            }
          }
        });

        expect(harness.keyDown(key), isTrue);
        expect(missingSelectedIds, isEmpty);
        expect(harness.context.document.featureById(feature.id), isNull);
        expect(harness.context.selection.selectedNodeIds, isEmpty);

        harness.context.history.undo();
        expect(harness.context.document.featureById(feature.id), isNotNull);
      });
    }

    test('restores selection when delete cannot start a transaction', () {
      final feature = harness.context.document.nodes.first;
      harness.context.selection.selectNode(feature.id);
      harness.context.history.begin('Pending edit');

      expect(
        () => harness.keyDown(LogicalKeyboardKey.delete),
        throwsStateError,
      );
      expect(harness.context.selection.selectedNodeIds, [feature.id]);
      expect(harness.context.document.nodeById(feature.id), same(feature));
    });
  });
}

EditorContext _labelContext(FeatureKind kind) => EditorContext(
  document: Document.fromFeatures([
    Feature(origin: Offset.zero, size: const Size(200, 48), kind: kind),
  ]),
);

/// Collects every text edit session [textEdit] opens from here on.
List<TextEditSession> _recordSessions(TextEditModel textEdit) {
  final sessions = <TextEditSession>[];
  textEdit.addListener(() {
    if (textEdit.session case final session?) sessions.add(session);
  });
  return sessions;
}
