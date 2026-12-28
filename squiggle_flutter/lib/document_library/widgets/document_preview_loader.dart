import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview.dart';
import 'package:squiggle_flutter/document_library/widgets/document_preview_placeholder.dart';
import 'package:squiggle_flutter/models/document_info.dart';
import 'package:squiggle_flutter/repositories/document_thumbnails.dart';

class DocumentPreviewLoader extends StatefulWidget {
  const DocumentPreviewLoader({super.key, required this.document});

  final DocumentInfo document;

  @override
  State<DocumentPreviewLoader> createState() => _DocumentPreviewLoaderState();
}

class _DocumentPreviewLoaderState extends State<DocumentPreviewLoader> {
  late Future<Uint8List?> _thumbnail;
  Brightness? _brightness;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (brightness == _brightness) return;
    _brightness = brightness;
    _thumbnail = _load(brightness);
  }

  @override
  void didUpdateWidget(DocumentPreviewLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.document.id != oldWidget.document.id ||
        widget.document.updatedAt != oldWidget.document.updatedAt) {
      _thumbnail = _load(_brightness!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _thumbnail,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const DocumentPreviewPlaceholder();
        }
        // No data also covers a document that cannot be read.
        return DocumentPreview(thumbnail: snapshot.data);
      },
    );
  }

  Future<Uint8List?> _load(Brightness brightness) =>
      context.read<DocumentThumbnails>().load(widget.document.id, brightness);
}
