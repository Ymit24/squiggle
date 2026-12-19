import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:squiggle_flutter/database/daos/documents_dao.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview_placeholder.dart';
import 'package:squiggle_flutter/document_library/widgets/empty_document_preview_glyph.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/document_info.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';

class DocumentPreviewLoader extends StatefulWidget {
  const DocumentPreviewLoader({super.key, required this.document});

  final DocumentInfo document;

  @override
  State<DocumentPreviewLoader> createState() => _DocumentPreviewLoaderState();
}

class _DocumentPreviewLoaderState extends State<DocumentPreviewLoader> {
  late Future<Document> _future;

  @override
  void initState() {
    super.initState();
    _future = _load(widget.document.id);
  }

  @override
  void didUpdateWidget(DocumentPreviewLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.document.id != oldWidget.document.id ||
        widget.document.updatedAt != oldWidget.document.updatedAt) {
      _future = _load(widget.document.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageRepository = context.read<ImageRepository>();

    return FutureBuilder<Document>(
      future: _future,
      builder: (context, snapshot) {
        final preview = snapshot.data;
        if (preview == null) return const DocumentPreviewPlaceholder();
        final thumbnail = DocumentPreview(
          nodes: preview.nodes,
          view: preview.session.camera.visibleWorld,
          imageRepository: imageRepository,
        );
        if (preview.nodes.isNotEmpty) return thumbnail;
        return Stack(
          children: [
            thumbnail,
            const Center(child: EmptyDocumentPreviewGlyph()),
          ],
        );
      },
    );
  }

  Future<Document> _load(String documentId) {
    final documents = context.read<DocumentsDao>();
    return _loadPreview(documents, documentId);
  }
}

/// The preview snapshot to draw; empty if the document cannot be read.
Future<Document> _loadPreview(DocumentsDao documents, String documentId) async {
  try {
    final stored = await documents.loadPreview(documentId);
    return stored == null ? Document() : Document.fromDataModel(stored);
  } on Object {
    return Document();
  }
}
