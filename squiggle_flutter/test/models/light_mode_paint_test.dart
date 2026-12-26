import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/create_feature_tool.dart';
import 'package:squiggle_flutter/tools/create_line_tool.dart';
import 'package:squiggle_flutter/tools/tool.dart';

const _white = 0xFFFFFFFF;
const _black = 0xFF121418;

void main() {
  late ImageRepository images;

  setUp(() => images = ImageRepository());
  tearDown(() => images.dispose());

  for (final (name, kind) in <(String, FeatureKind)>[
    ('text', FeatureKindText('HHHH', fontSize: 40)),
    (
      'an arrow',
      FeatureKindPolyline(
        const [Offset.zero, Offset(100, 0)],
        strokeWidth: 4,
        endEndCap: LineEndCap.arrow,
      ),
    ),
    (
      'an image border',
      FeatureKindImage(
        'missing',
        strokeColor: const Color(_white),
        strokeWidth: 4,
      ),
    ),
  ]) {
    test('white $name turns black on a light canvas', () async {
      final feature = Feature(
        origin: const Offset(20, 20),
        size: const Size(140, 60),
        kind: kind,
      );
      Future<Set<int>> paintedIn(Brightness brightness) => _opaqueColors(
        (canvas) => feature.paint(canvas, images, brightness: brightness),
      );

      final dark = await paintedIn(Brightness.dark);
      expect(dark, contains(_white));
      expect(dark, isNot(contains(_black)));

      final light = await paintedIn(Brightness.light);
      expect(light, contains(_black));
      expect(light, isNot(contains(_white)));
    });
  }

  for (final (name, tool) in <(String, Tool)>[
    ('shape', CreateFeatureTool.rect()),
    ('line', CreateLineTool()),
  ]) {
    test('a $name looks the same while drawn as once committed', () async {
      final context = EditorContext(document: Document())..setTool(tool);
      addTearDown(context.dispose);
      const start = Offset(20, 20);
      const end = Offset(120, 80);
      final model = context.tool;
      for (final (send, point) in [
        (model.onPointerDown, start),
        (model.onPointerMove, start),
        (model.onPointerMove, end),
      ]) {
        send(
          context,
          point,
          context.camera,
          isShiftPressed: false,
          isAltPressed: false,
        );
      }

      final drawing = await _opaqueColors(
        (canvas) => tool.paint(
          canvas,
          context.camera,
          context,
          images,
          brightness: Brightness.light,
        ),
      );
      model.onPointerUp(
        context,
        end,
        context.camera,
        isShiftPressed: false,
        isAltPressed: false,
      );
      final committed = await _opaqueColors(
        (canvas) => context.document.nodes.single.paint(
          canvas,
          images,
          brightness: Brightness.light,
        ),
      );

      expect(drawing, contains(_black));
      expect(drawing, committed);
    });
  }
}

/// Every fully opaque ARGB color [paint] leaves on a transparent canvas.
Future<Set<int>> _opaqueColors(void Function(Canvas canvas) paint) async {
  final recorder = PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(200, 120);
  final pixels = (await image.toByteData())!;
  image.dispose();
  picture.dispose();
  return {
    for (var i = 0; i < pixels.lengthInBytes; i += 4)
      if (pixels.getUint32(i) case final rgba when rgba & 0xFF == 0xFF)
        0xFF000000 | rgba >> 8,
  };
}
