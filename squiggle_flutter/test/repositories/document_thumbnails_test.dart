import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/active_document_coordinator.dart';
import 'package:squiggle_flutter/repositories/document_list_notifier.dart';
import 'package:squiggle_flutter/repositories/document_thumbnails.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

import '../support/test_database.dart';

const _fill = Color(0xFF123456);

Feature _box(Offset origin, {Size size = const Size(100, 100)}) => Feature(
  origin: origin,
  size: size,
  kind: FeatureKindRectangle(fillColor: _fill),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late ImageRepository images;
  late EditorContext context;
  late DocumentListNotifier documentList;
  late ActiveDocumentCoordinator active;
  late DocumentThumbnails thumbnails;

  setUp(() {
    database = createTestDatabase();
    images = ImageRepository(images: database.imagesDao);
    context = EditorContext(document: Document());
    documentList = DocumentListNotifier(documentsDao: database.documentsDao);
    active = ActiveDocumentCoordinator(
      documentsDao: database.documentsDao,
      appStateDao: database.appStateDao,
      documentList: documentList,
      context: context,
    );
    thumbnails = DocumentThumbnails(
      documentsDao: database.documentsDao,
      activeDocument: active,
      images: images,
    );
  });
  tearDown(() async {
    active.dispose();
    documentList.dispose();
    context.dispose();
    images.dispose();
    await database.close();
  });

  Future<String> store(Document document) async {
    final info = await database.documentsDao.create(name: 'Doc');
    await database.documentsDao.save(info.id, document.toDataModel());
    return info.id;
  }

  test('the frame keeps the whole view and its center', () {
    for (final size in const [Size(1600, 900), Size(500, 2000)]) {
      final view = const Offset(-30, 70) & size;
      final frame = DocumentThumbnails.frameFor(view);

      expect(frame.size.aspectRatio, closeTo(4 / 3, 1e-9));
      expect(frame.center, view.center);
      expect(frame.expandToInclude(view), frame);
    }
  });

  test('draws the saved view of a very large document', () async {
    // The camera looks at one box; thousands more lie far outside its view.
    final document = Document.fromFeatures([
      _box(const Offset(-50, -50)),
      for (var i = 0; i < 20000; i++)
        _box(Offset(5000.0 + i % 200 * 150, (i ~/ 200) * 150)),
    ]);
    document.session.camera.centerOn(Offset.zero, Camera.defaultViewport);

    final png = await thumbnails.load(await store(document), Brightness.dark);

    final pixels = await _Pixels.decode(png!);
    expect(pixels.size, DocumentThumbnails.size);
    expect(pixels.at(320, 240), _fill);
    expect(pixels.at(10, 10).a, 0);
    expect(pixels.at(630, 240).a, 0);
  });

  test('zooming far out still shows every part of the content', () async {
    final document = Document.fromFeatures([
      _box(Offset.zero, size: const Size(2000, 2000)),
      _box(const Offset(30000, 20000), size: const Size(2000, 2000)),
    ]);
    document.session.camera
      ..zoom = 25
      ..centerOn(const Offset(16000, 11000), Camera.defaultViewport);

    final png = await thumbnails.load(await store(document), Brightness.dark);

    final pixels = await _Pixels.decode(png!);
    final scale = 640 / (1280 * 25);
    expect(pixels.at(320 + (-15000 * scale).round(), 240 - 200), _fill);
    expect(pixels.at(320 + (15000 * scale).round(), 240 + 200), _fill);
  });

  test('is drawn once per theme and again after a change', () async {
    final id = await store(Document.fromFeatures([_box(Offset.zero)]));
    final first = await thumbnails.load(id, Brightness.dark);
    expect(await thumbnails.load(id, Brightness.dark), first);
    expect(
      await database.documentsDao.loadThumbnail(id, Brightness.light),
      isNull,
    );

    await database.documentsDao.saveCamera(id, const data.CameraView(x: 40));
    expect(await thumbnails.load(id, Brightness.dark), isNot(first));
  });

  test('a drawing that an edit overtakes is not stored', () async {
    final id = await store(
      Document.fromFeatures([
        for (var i = 0; i < 3000; i++) _box(Offset(i % 50 * 5, 0)),
      ]),
    );
    await active.initialize();
    final other = await database.documentsDao.create(name: 'Other');
    await active.openDocument(other.id);

    final drawing = thumbnails.load(id, Brightness.dark);
    await active.openDocument(id);
    context.history.run('Add', (transaction) {
      transaction.add(_box(const Offset(600, 0)));
    });
    await active.flush();

    expect(await drawing, isNotNull);
    expect(
      await database.documentsDao.loadThumbnail(id, Brightness.dark),
      isNull,
    );
  });

  test('draws the open document from memory, in its own viewport', () async {
    final id = await store(
      Document.fromFeatures([_box(const Offset(600, 450))]),
    );
    await active.openDocument(id);
    context.viewport.size = const Size(800, 600);
    // Reading the body back would now fail.
    await database
        .update(database.documentBodies)
        .write(const DocumentBodiesCompanion(body: Value('broken')));

    final pixels = await _Pixels.decode(
      (await thumbnails.load(id, Brightness.dark))!,
    );

    // World (650, 500) of an 800x600 view is (520, 400) of the thumbnail.
    expect(pixels.at(520, 400), _fill);
    expect(pixels.at(320, 240).a, 0);
  });

  test('empty and missing documents have none', () async {
    expect(
      await thumbnails.load(await store(Document()), Brightness.dark),
      isNull,
    );
    expect(await thumbnails.load('missing', Brightness.dark), isNull);
  });

  test('waits for images instead of drawing their placeholder', () async {
    final imported = await images.importPngBytes(await _solidPng(_fill));
    final document = Document.fromFeatures([
      Feature(
        origin: const Offset(-200, -200),
        size: const Size(400, 400),
        kind: FeatureKindImage(imported!.imageId),
      ),
    ]);
    document.session.camera.centerOn(Offset.zero, Camera.defaultViewport);
    final id = await store(document);
    // Nothing is decoded yet in a fresh repository.
    final fresh = ImageRepository(images: database.imagesDao);
    addTearDown(fresh.dispose);

    final png = await DocumentThumbnails(
      documentsDao: database.documentsDao,
      activeDocument: active,
      images: fresh,
    ).load(id, Brightness.dark);

    expect((await _Pixels.decode(png!)).at(320, 240), _fill);
  });
}

Future<Uint8List> _solidPng(Color color) async {
  final recorder = PictureRecorder();
  Canvas(recorder).drawPaint(Paint()..color = color);
  final image = await recorder.endRecording().toImage(8, 8);
  final bytes = await image.toByteData(format: ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

class _Pixels {
  _Pixels(this.size, this._rgba);

  final Size size;
  final ByteData _rgba;

  static Future<_Pixels> decode(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final bytes = await image.toByteData();
    return _Pixels(
      Size(image.width.toDouble(), image.height.toDouble()),
      bytes!,
    );
  }

  Color at(int x, int y) {
    final offset = (y * size.width.toInt() + x) * 4;
    final rgba = _rgba.getUint32(offset);
    return Color((rgba & 0xFF) << 24 | rgba >> 8);
  }
}
