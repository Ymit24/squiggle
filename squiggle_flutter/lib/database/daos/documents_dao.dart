import 'dart:ui' show Brightness;

import 'package:data_models/data_models.dart' as data;
import 'package:drift/drift.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/database/image_references.dart';
import 'package:squiggle_flutter/database/tables/document_views.dart';
import 'package:squiggle_flutter/database/tables/documents.dart';
import 'package:squiggle_flutter/database/tables/images.dart';
import 'package:squiggle_flutter/models/document_info.dart';
import 'package:uuid/uuid.dart';

part 'documents_dao.g.dart';

/// Documents are identified by [DocumentMetadatas.id]. The
/// [DocumentMetadatas.name] column is the source of truth for a document's
/// name; the name inside the stored body is ignored on load.
@DriftAccessor(
  tables: [DocumentMetadatas, DocumentBodies, DocumentViews, ImageRefs],
)
class DocumentsDao extends DatabaseAccessor<AppDatabase>
    with _$DocumentsDaoMixin {
  DocumentsDao(super.attachedDatabase);

  final Map<String, int> _revisions = {};

  /// Changes whenever the body or camera of [id] is written. Read it before
  /// reading a document to draw, and pass it to [saveThumbnail].
  int revisionOf(String id) => _revisions[id] ?? 0;

  /// Document metadata, most recently updated first. Never reads bodies.
  Future<List<DocumentInfo>> list() async {
    final rows = await (select(
      documentMetadatas,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
    return rows.map(_toInfo).toList();
  }

  /// Creates an empty document named [name].
  Future<DocumentInfo> create({required String name}) {
    final now = attachedDatabase.clock();
    final id = const Uuid().v4();
    return transaction(() async {
      await into(documentMetadatas).insert(
        DocumentMetadatasCompanion.insert(
          id: id,
          name: name,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _writeBody(id, data.Document(name: name));
      return DocumentInfo(id: id, name: name, updatedAt: now);
    });
  }

  /// Returns the document, or null if [id] does not exist.
  ///
  /// Throws if the stored body cannot be decoded; callers decide how to
  /// surface that, and the stored row is left untouched.
  Future<data.Document?> load(String id) async {
    final query = select(documentMetadatas).join([
      innerJoin(
        documentBodies,
        documentBodies.documentId.equalsExp(documentMetadatas.id),
      ),
      leftOuterJoin(
        documentViews,
        documentViews.documentId.equalsExp(documentMetadatas.id),
        useColumns: false,
      ),
    ]);
    query
      ..where(documentMetadatas.id.equals(id))
      ..addColumns([documentViews.x, documentViews.y, documentViews.zoom]);
    final row = await query.getSingleOrNull();
    if (row == null) {
      return null;
    }

    final stored = data.Document.decode(row.read(documentBodies.body)!);
    return data.Document(
      name: row.read(documentMetadatas.name)!,
      nodes: stored.nodes,
      groups: stored.groups,
      session: data.DocumentSession(
        brushes: stored.session.brushes,
        activeBrushId: stored.session.activeBrushId,
        camera: _readCamera(row) ?? stored.session.camera,
      ),
    );
  }

  /// The stored thumbnail of [id] for [brightness], or null if it has not been
  /// drawn since the document last changed.
  Future<Uint8List?> loadThumbnail(String id, Brightness brightness) {
    final png = _thumbnailFor(brightness);
    final query = selectOnly(documentViews)
      ..addColumns([png])
      ..where(documentViews.documentId.equals(id));
    return query.map((row) => row.read(png)).getSingleOrNull();
  }

  /// Stores the thumbnail of [id] as drawn from [camera], which becomes the
  /// document's camera if it has none. Does nothing if [id] no longer exists,
  /// or has changed since [revision], which makes [png] outdated.
  Future<void> saveThumbnail(
    String id,
    data.CameraView camera,
    Brightness brightness,
    Uint8List png, {
    required int revision,
  }) => transaction(() async {
    if (!await _exists(id) || revisionOf(id) != revision) return;
    final drawn = RawValuesInsertable<DocumentViewRow>({
      _thumbnailFor(brightness).name: Variable(png),
    });
    await into(documentViews)
        .insert(_viewAt(id, camera), mode: InsertMode.insertOrIgnore);
    await (update(
      documentViews,
    )..where((t) => t.documentId.equals(id))).write(drawn);
  });

  /// Stores where [id] is viewed from and drops its thumbnails, which show
  /// another view. Not an edit: `updatedAt` and the body stay as they are.
  /// Does nothing if [id] no longer exists.
  Future<void> saveCamera(String id, data.CameraView camera) =>
      transaction(() async {
        if (!await _exists(id)) return;
        // Inside the transaction, so whoever reads the new revision can no
        // longer read the old content.
        _revisions[id] = revisionOf(id) + 1;
        await into(documentViews).insertOnConflictUpdate(
          _viewAt(
            id,
            camera,
          ).copyWith(lightPng: const Value(null), darkPng: const Value(null)),
        );
      });

  /// Replaces the body, camera, and image references of [id], and bumps
  /// `updatedAt`.
  ///
  /// The name inside [document] is ignored; use [rename]. Does nothing if
  /// [id] no longer exists, e.g. an autosave racing a delete.
  Future<void> save(String id, data.Document document) {
    return transaction(() async {
      if (!await _touch(id)) {
        return;
      }

      await _writeBody(id, document);
      await (delete(imageRefs)..where((t) => t.documentId.equals(id))).go();
      await batch(
        (batch) => batch.insertAll(imageRefs, [
          for (final hash in imageHashesIn(document.nodes))
            ImageRefsCompanion.insert(documentId: id, imageHash: hash),
        ]),
      );
    });
  }

  Future<void> rename(String id, String name) =>
      (update(documentMetadatas)..where((t) => t.id.equals(id))).write(
        DocumentMetadatasCompanion(
          name: Value(name),
          updatedAt: Value(attachedDatabase.clock()),
        ),
      );

  /// Deletes the document and, by cascade, its body and image references.
  Future<void> remove(String id) =>
      (delete(documentMetadatas)..where((t) => t.id.equals(id))).go();

  Future<bool> _touch(String id) async {
    final updated =
        await (update(documentMetadatas)..where((t) => t.id.equals(id))).write(
          DocumentMetadatasCompanion(
            updatedAt: Value(attachedDatabase.clock()),
          ),
        );
    return updated > 0;
  }

  Future<bool> _exists(String id) async {
    final row = await (select(
      documentMetadatas,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row != null;
  }

  Future<void> _writeBody(String id, data.Document document) async {
    await into(documentBodies).insertOnConflictUpdate(
      DocumentBodiesCompanion.insert(
        documentId: id,
        formatVersion: data.dataModelFormatVersion,
        body: document.encode(),
      ),
    );
    await saveCamera(id, document.session.camera ?? const data.CameraView());
  }

  /// The stored camera, or null if [row] has no [DocumentViews] row.
  data.CameraView? _readCamera(TypedResult row) {
    final x = row.read(documentViews.x);
    if (x == null) return null;
    return data.CameraView(
      x: x,
      y: row.read(documentViews.y)!,
      zoom: row.read(documentViews.zoom)!,
    );
  }

  DocumentViewsCompanion _viewAt(String id, data.CameraView camera) =>
      DocumentViewsCompanion.insert(
        documentId: id,
        x: camera.x,
        y: camera.y,
        zoom: camera.zoom,
      );

  GeneratedColumn<Uint8List> _thumbnailFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? documentViews.darkPng
      : documentViews.lightPng;

  DocumentInfo _toInfo(DocumentMetadata row) =>
      DocumentInfo(id: row.id, name: row.name, updatedAt: row.updatedAt);
}
