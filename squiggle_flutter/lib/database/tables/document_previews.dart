import 'package:drift/drift.dart';
import 'package:squiggle_flutter/database/tables/documents.dart';

/// Bounded copies of [DocumentBodies] for library thumbnails, in their own
/// table so reading one never touches the full body.
@DataClassName('DocumentPreviewRow')
class DocumentPreviews extends Table {
  TextColumn get documentId =>
      text().references(DocumentMetadatas, #id, onDelete: KeyAction.cascade)();

  /// `previewOf` the document, as `data.Document.encode()`.
  TextColumn get body => text()();

  @override
  Set<Column<Object>> get primaryKey => {documentId};
}
