import 'package:drift/drift.dart';
import 'package:squiggle_flutter/database/tables/documents.dart';

/// Where each document was last viewed, and pictures of what that showed.
///
/// Apart from [DocumentBodies] so moving the camera never rewrites content.
/// Absent for documents last saved before this table existed.
@DataClassName('DocumentViewRow')
class DocumentViews extends Table {
  TextColumn get documentId =>
      text().references(DocumentMetadatas, #id, onDelete: KeyAction.cascade)();

  RealColumn get x => real()();
  RealColumn get y => real()();
  RealColumn get zoom => real()();

  /// Library thumbnails, one per theme because node colors adapt to it.
  /// Cleared whenever the body or camera changes, so one that is present is
  /// always current; drawn again when next needed.
  BlobColumn get lightPng => blob().nullable()();
  BlobColumn get darkPng => blob().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {documentId};
}
