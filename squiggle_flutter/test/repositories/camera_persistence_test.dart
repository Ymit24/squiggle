import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/database/daos/documents_dao.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/repositories/active_document_coordinator.dart';
import 'package:squiggle_flutter/repositories/document_list_notifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late AppDatabase database;
  late _CountingDocumentsDao dao;
  late EditorContext context;
  late DocumentListNotifier documentList;
  late ActiveDocumentCoordinator active;

  setUp(() async {
    now = DateTime.utc(2026);
    database = AppDatabase(
      NativeDatabase.memory(),
      clock: () => now = now.add(const Duration(minutes: 1)),
    );
    dao = _CountingDocumentsDao(database);
    context = EditorContext(document: Document());
    documentList = DocumentListNotifier(documentsDao: dao);
    active = ActiveDocumentCoordinator(
      documentsDao: dao,
      appStateDao: database.appStateDao,
      documentList: documentList,
      context: context,
    );
    await active.initialize();
    dao
      ..bodySaves = 0
      ..cameraSaves = 0;
  });

  tearDown(() async {
    active.dispose();
    documentList.dispose();
    context.dispose();
    await database.close();
  });

  Future<Camera> storedCamera(String id) async =>
      Document.fromDataModel((await dao.load(id))!).session.camera;

  Future<DateTime> updatedAt(String id) async =>
      (await dao.list()).firstWhere((doc) => doc.id == id).updatedAt;

  void moveCamera(Offset location, double zoom) {
    context.camera
      ..location = location
      ..zoom = zoom;
    context.notifyViewportChanged();
  }

  test(
    'each document opens at its own camera, never the previous one',
    () async {
      final firstId = active.activeId!;
      moveCamera(const Offset(120, -40), 2.5);
      final second = await active.createDocument(name: 'Second');

      expect(context.camera, Camera());
      moveCamera(const Offset(-7, 9), 0.5);
      await active.openDocument(firstId);
      expect(
        context.camera,
        Camera(location: const Offset(120, -40), zoom: 2.5),
      );

      await active.openDocument(second.id);
      expect(context.camera, Camera(location: const Offset(-7, 9), zoom: 0.5));
      expect(
        await storedCamera(firstId),
        Camera(location: const Offset(120, -40), zoom: 2.5),
      );
    },
  );

  test('camera moves settle into one write that keeps updatedAt', () async {
    final id = active.activeId!;
    final before = await updatedAt(id);
    for (var step = 1; step <= 20; step++) {
      context.panByScreenDelta(Offset(step.toDouble(), 0));
    }
    await pumpEventQueue();
    expect(dao.cameraSaves, 0);

    await Future<void>.delayed(ActiveDocumentCoordinator.cameraSaveDelay * 1.5);
    await active.flush();

    expect((dao.cameraSaves, dao.bodySaves), (1, 0));
    expect(await storedCamera(id), context.camera);
    expect(await updatedAt(id), before);
    expect(context.history.canUndo, isFalse);
  });

  test('flush writes a pending camera once and only when it moved', () async {
    final id = active.activeId!;
    final before = await updatedAt(id);
    await active.flush();
    expect(dao.cameraSaves, 0);

    moveCamera(const Offset(3, 4), 3);
    await active.flush();
    await active.flush();

    expect((dao.cameraSaves, dao.bodySaves), (1, 0));
    expect(await storedCamera(id), context.camera);
    expect(await updatedAt(id), before);
    // The settle timer was cancelled by the flush and writes nothing later.
    await Future<void>.delayed(ActiveDocumentCoordinator.cameraSaveDelay * 1.5);
    expect(dao.cameraSaves, 1);
  });

  test('an edit still bumps updatedAt and carries the camera', () async {
    final id = active.activeId!;
    final before = await updatedAt(id);
    moveCamera(const Offset(10, 10), 2);
    context.history.run('Add feature', (transaction) {
      transaction.add(
        Feature(
          origin: Offset.zero,
          size: const Size(10, 10),
          kind: FeatureKindRectangle(),
        ),
      );
    });
    await active.flush();

    expect(dao.bodySaves, 1);
    expect((await updatedAt(id)).isAfter(before), isTrue);
    expect(await storedCamera(id), context.camera);
  });
}

class _CountingDocumentsDao extends DocumentsDao {
  _CountingDocumentsDao(super.attachedDatabase);

  int bodySaves = 0;
  int cameraSaves = 0;

  @override
  Future<void> save(String id, data.Document document) {
    bodySaves++;
    return super.save(id, document);
  }

  @override
  Future<void> saveCamera(String id, data.CameraView camera) {
    cameraSaves++;
    return super.saveCamera(id, camera);
  }
}
