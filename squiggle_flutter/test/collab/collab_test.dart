import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/collab/collab.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/repositories/active_document_coordinator.dart';
import 'package:squiggle_flutter/repositories/document_list_notifier.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

import '../support/test_database.dart';

/// A 1x1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Everything one running app holds.
class _App {
  _App({this.silenceLimit = const Duration(seconds: 30)});

  final Duration silenceLimit;
  final AppDatabase database = createTestDatabase();
  final EditorContext context = EditorContext(document: Document());
  late final images = ImageRepository(images: database.imagesDao);
  late final list = DocumentListNotifier(documentsDao: database.documentsDao);
  late final active = ActiveDocumentCoordinator(
    documentsDao: database.documentsDao,
    appStateDao: database.appStateDao,
    documentList: list,
    context: context,
  );
  late final collab = Collab(
    context: context,
    activeDocument: active,
    imageRepository: images,
    silenceLimit: silenceLimit,
  );

  Document get document => context.document;

  /// Nodes in paint order, as far as another app can tell them apart.
  List<String> get picture => [
    for (final node in document.nodes) '${node.id.value}@${node.origin.dx}',
  ];

  Feature add(double x, {FeatureKind? kind}) {
    final feature = Feature(
      origin: Offset(x, 0),
      size: const Size(10, 10),
      kind: kind ?? FeatureKindRectangle(),
    );
    context.history.run('Add', (transaction) => transaction.add(feature));
    return feature;
  }

  void move(NodeId id, double x) => context.history.run(
    'Move',
    (transaction) => transaction.update(
      document.requireNodeById(id),
      (node) => node.origin = Offset(x, 0),
    ),
  );

  Future<void> close() async {
    collab.dispose();
    await active.flush();
    active.dispose();
    list.dispose();
    context.dispose();
    await database.close();
  }
}

Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 500 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(condition(), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Each app in a test has its own database, which is intended.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Collab over real sockets', () {
    late _App host;
    late _App guest;
    late String link;

    Future<void> join(_App app) async {
      await app.collab.join(link);
      expect(app.collab.error, isNull);
    }

    setUp(() async {
      // The test binding stubs out HTTP, which WebSockets connect through.
      HttpOverrides.global = null;
      host = _App();
      guest = _App();
      await host.active.initialize();
      await guest.active.initialize();
      host.collab.port = 0;
      await host.collab.host();
      final offered = Uri.parse(host.collab.session!.links.first);
      link = offered.replace(host: '127.0.0.1').toString();
    });

    tearDown(() async {
      await guest.close();
      await host.close();
    });

    Future<void> converged(_App other) =>
        _until(() => other.picture.join() == host.picture.join());

    test('a guest downloads the document and keeps a copy', () async {
      host.add(1);
      final guestOwn = guest.active.activeId;

      await join(guest);

      expect(guest.picture, host.picture);
      expect(guest.active.activeId, isNot(guestOwn));
      guest.collab.leave();
      await guest.active.flush();
      final stored = await guest.database.documentsDao.load(
        guest.active.activeId!,
      );
      expect(stored!.nodes, hasLength(1));
    });

    test('edits, undo and redo travel both ways', () async {
      await join(guest);

      final added = host.add(1);
      await converged(guest);
      guest.move(added.id, 50);
      await converged(guest);
      await _until(() => host.picture.single.endsWith('@50.0'));

      guest.context.undo();
      await _until(() => host.picture.single.endsWith('@1.0'));
      guest.context.redo();
      await _until(() => host.picture.single.endsWith('@50.0'));
      host.context.undo();
      await _until(() => guest.document.nodes.isEmpty);
    });

    test('new nodes made at the same moment get different ids', () async {
      await join(guest);

      host.add(1);
      guest.add(2);

      await _until(() => host.document.nodes.length == 2);
      await converged(guest);
    });

    test('concurrent edits to a node settle on one of them', () async {
      final added = host.add(1);
      await join(guest);

      host.move(added.id, 10);
      guest.move(added.id, 20);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(guest.picture, host.picture);
    });

    test('changes wait for a gesture and survive cancelling it', () async {
      final mine = host.add(1);
      final third = _App();
      addTearDown(third.close);
      await third.active.initialize();
      await join(guest);
      await join(third);

      host.context.history.begin('Drag');
      host.context.history.active.update(mine, (node) {
        node.origin = const Offset(99, 0);
      });
      guest.add(2);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(host.document.nodes, hasLength(1));

      host.context.history.cancel();

      expect(host.document.nodes, hasLength(2));
      expect(mine.origin.dx, 1);
      // The host relays the change once it has applied it.
      await converged(guest);
      await converged(third);
    });

    test('undo after someone else added a node keeps theirs', () async {
      await join(guest);
      host.add(1);
      await converged(guest);
      guest.add(2);
      await _until(() => host.document.nodes.length == 2);

      host.context.undo();

      expect(host.document.nodes.single.origin.dx, 2);
      await converged(guest);
    });

    test('images added during a session reach the other side', () async {
      await join(guest);
      final imported = (await host.images.importPngBytes(_png))!;

      host.add(1, kind: FeatureKindImage(imported.imageId));

      await converged(guest);
      expect(await guest.images.readPngBytes(imported.imageId), _png);
      // Saving a document that references a missing image would fail.
      await guest.active.flush();
    });

    test('images already in the document arrive with it', () async {
      final imported = (await host.images.importPngBytes(_png))!;
      host.add(1, kind: FeatureKindImage(imported.imageId));

      await join(guest);

      expect(await guest.images.readPngBytes(imported.imageId), _png);
    });

    test('pointer and selection are shared, then dropped on leave', () async {
      final added = host.add(1);
      await join(guest);

      guest.context.selection.setSelection([added.id]);
      guest.collab.session!.moveCursor(const Offset(3, 4));

      final seen = host.collab.session!;
      await _until(() => seen.participants[1]?.cursor == const Offset(3, 4));
      expect(seen.participants[1]!.selection, [added.id]);
      expect(seen.participants[1]!.name, 'Guest 1');
      await _until(() => guest.collab.session!.participants[0]?.name == 'Host');

      guest.collab.leave();
      await _until(() => seen.participants.isEmpty);
    });

    test('guests are told when the host stops', () async {
      await join(guest);

      host.collab.leave();

      await _until(() => guest.collab.session == null);
      expect(guest.collab.error, isNotNull);
    });

    test('opening another document ends the session', () async {
      await join(guest);

      await host.active.createDocument(name: 'Elsewhere');

      expect(host.collab.session, isNull);
      await _until(() => guest.collab.session == null);
    });

    test('a guest gives up on a host that goes quiet', () async {
      // Stands in for a host whose machine slept or left the network.
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.transform(WebSocketTransformer()).listen((socket) {
        socket.add(
          jsonEncode({
            'type': 'welcome',
            'id': 1,
            'name': 'Quiet',
            'document': host.document.toDataModel().toJson(),
            'images': <String>[],
          }),
        );
      });
      final app = _App(silenceLimit: const Duration(milliseconds: 200));
      addTearDown(app.close);
      await app.active.initialize();

      await app.collab.join('ws://127.0.0.1:${server.port}/');
      expect(app.collab.session, isNotNull);

      await _until(() => app.collab.session == null);
      expect(app.collab.error, isNotNull);
    });

    test('a link with the wrong secret is refused', () async {
      link = Uri.parse(link).replace(path: '/guess').toString();

      await guest.collab.join(link);

      expect(guest.collab.session, isNull);
      expect(guest.collab.error, isNotNull);
    });
  });
}
