import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/node_layout.dart';
import 'package:squiggle_flutter/models/text_feature_placement.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/services/node_fragment.dart';
import 'package:super_clipboard/super_clipboard.dart';

const _clipboardFormatPrefix = 'squiggle-nodes:';
const _clipboardPrefix = '${_clipboardFormatPrefix}4:';

/// Version 3 payloads nested group children in parent coordinates.
const _nestedClipboardPrefix = '${_clipboardFormatPrefix}3:';

Future<bool> copySelectedNodesToClipboard({
  required EditorContext context,
  required ImageRepository imageRepository,
}) async {
  final units = ResolvedSelection.of(context).units;
  if (units.isEmpty) return false;

  final payload = await encodeNodesForClipboard(
    NodeFragment.copy(context.document, units),
    imageRepository,
  );
  return _writeClipboardPlainText('$_clipboardPrefix$payload');
}

Future<void> cutSelectedNodesToClipboard({
  required EditorContext context,
  required ImageRepository imageRepository,
}) async {
  final selectedIds = context.selection.selectedNodeIds.toSet();
  final copied = await copySelectedNodesToClipboard(
    context: context,
    imageRepository: imageRepository,
  );
  if (!copied) return;

  context.cancelInteraction();
  context.history.run('Cut', (transaction) {
    transaction.removeAll(selectedIds);
  });
  context.refreshSelection();
}

Future<void> pasteFromClipboard({
  required EditorContext context,
  required ImageRepository imageRepository,
}) async {
  final center = context.worldCenterAtViewportCenter();
  if (center == null) return;

  final fragment = await _readFragmentForPaste(
    context: context,
    imageRepository: imageRepository,
  );
  if (fragment == null) return;

  centerNodesAt(fragment.nodes, center);
  context.cancelInteraction();
  // Pasted nodes join the entered group, on top of its members.
  final scope = ResolvedSelection.of(context).enteredGroup?.id;
  late final List<NodeId> pasted;
  context.history.run('Paste', (transaction) {
    final copies = fragment.insertInto(
      transaction,
      index: context.document.insertionIndexIn(scope),
      parent: scope,
    );
    retargetCopies(context.document, copies.copiesById);
    pasted = copies.topLevel;
  });
  context.selection.setSelection(pasted);
}

/// The payload includes each referenced PNG once, independent of local storage.
Future<String> encodeNodesForClipboard(
  NodeFragment fragment,
  ImageRepository imageRepository,
) async {
  final images = <String, String>{};
  final imageIds = _imagesIn(fragment.nodes)
      .map((image) => image.imageId)
      .toSet();

  for (final imageId in imageIds) {
    final bytes = await imageRepository.readPngBytes(imageId);
    if (bytes == null) {
      throw StateError('Missing clipboard image: $imageId');
    }
    images[imageId] = base64Encode(bytes);
  }

  return jsonEncode({...fragment.detached().toJson(), 'images': images});
}

/// Returns the payload's nodes and groups, or null for an invalid payload.
/// [nested] payloads use clipboard format 3, whose groups held their children.
Future<NodeFragment?> decodeNodesFromClipboard(
  String payload,
  ImageRepository imageRepository, {
  bool nested = false,
}) async {
  try {
    final json = jsonDecode(payload) as Map<String, dynamic>;
    final fragment = NodeFragment.fromJson(
      nested ? data.flattenNestedGroups(json['nodes'] as List<dynamic>) : json,
    );
    final images = Map<String, dynamic>.from(json['images'] as Map);
    await _importImageAttachments(fragment.nodes, images, imageRepository);
    return fragment.nodes.isEmpty ? null : fragment;
  } on Object {
    return null;
  }
}

Future<NodeFragment?> _readFragmentForPaste({
  required EditorContext context,
  required ImageRepository imageRepository,
}) async {
  final fragment = await _fragmentFromClipboardText(
    await _readClipboardPlainText(),
    context: context,
    imageRepository: imageRepository,
  );
  if (fragment != null) return fragment;

  final image = await _readImageForPaste(
    context: context,
    imageRepository: imageRepository,
  );
  return image == null ? null : NodeFragment(nodes: [image], groups: []);
}

/// Widest a pasted plain-text label gets before it wraps, in world units.
const _maxPastedTextWidth = 600.0;

Future<NodeFragment?> _fragmentFromClipboardText(
  String? text, {
  required EditorContext context,
  required ImageRepository imageRepository,
}) async {
  if (text == null) return null;

  for (final (prefix, nested) in [
    (_clipboardPrefix, false),
    (_nestedClipboardPrefix, true),
  ]) {
    if (text.startsWith(prefix)) {
      return decodeNodesFromClipboard(
        text.substring(prefix.length),
        imageRepository,
        nested: nested,
      );
    }
  }

  // Unsupported Squiggle payloads must not become canvas text.
  if (text.startsWith(_clipboardFormatPrefix) || text.trim().isEmpty) {
    return null;
  }

  final pasted = newTextFeatureAt(
    Offset.zero,
    text,
    configureKind: context.brushes.active.applyTo,
  );
  // A pasted paragraph wraps instead of becoming one enormous line.
  final wrapped = pasted.width <= _maxPastedTextWidth
      ? pasted
      : newTextFeatureAt(
          Offset.zero,
          text,
          fixedWidth: _maxPastedTextWidth,
          configureKind: context.brushes.active.applyTo,
        );
  return NodeFragment(nodes: [wrapped], groups: []);
}

Future<Feature?> _readImageForPaste({
  required EditorContext context,
  required ImageRepository imageRepository,
}) async {
  final bytes = await _readClipboardPngBytes();
  if (bytes == null) return null;

  final imported = await imageRepository.importPngBytes(bytes);
  if (imported == null) return null;

  final feature = Feature(
    origin: Offset.zero,
    size: clampImageWorldSize(imported.intrinsicSize),
    kind: FeatureKindImage(imported.imageId),
  );
  context.brushes.active.applyTo(feature.kind);
  return feature;
}

/// Only mutates image references on newly decoded nodes.
Future<void> _importImageAttachments(
  List<Node> nodes,
  Map<String, dynamic> images,
  ImageRepository imageRepository,
) async {
  final importedIds = <String, String>{};

  for (final image in _imagesIn(nodes)) {
    final originalId = image.imageId;
    final importedId = importedIds[originalId];
    if (importedId != null) {
      image.imageId = importedId;
      continue;
    }

    final encoded = images[originalId] as String?;
    if (encoded == null) {
      throw FormatException('Missing image attachment: $originalId');
    }

    final imported = await imageRepository.importPngBytes(
      base64Decode(encoded),
    );
    if (imported == null) {
      throw const FormatException('Invalid image attachment');
    }

    importedIds[originalId] = imported.imageId;
    image.imageId = imported.imageId;
  }
}

Iterable<FeatureKindImage> _imagesIn(Iterable<Node> nodes) => nodes
    .whereType<Feature>()
    .map((feature) => feature.kind)
    .whereType<FeatureKindImage>();

Future<bool> _writeClipboardPlainText(String text) async {
  final clipboard = SystemClipboard.instance;
  if (clipboard == null) return false;

  final item = DataWriterItem(suggestedName: 'squiggle-nodes');
  item.add(Formats.plainText(text));
  await clipboard.write([item]);
  return true;
}

Future<String?> _readClipboardPlainText() async {
  final clipboard = SystemClipboard.instance;
  if (clipboard == null) return null;

  final reader = await clipboard.read();
  for (final item in reader.items) {
    if (item.canProvide(Formats.plainText)) {
      return item.readValue(Formats.plainText);
    }
  }
  return null;
}

Future<Uint8List?> _readClipboardPngBytes() async {
  final clipboard = SystemClipboard.instance;
  if (clipboard == null) return null;

  final reader = await clipboard.read();
  for (final item in reader.items) {
    if (!item.canProvide(Formats.png)) continue;

    final completer = Completer<Uint8List?>();
    final progress = item.getFile(
      Formats.png,
      (file) async {
        try {
          completer.complete(await file.readAll());
        } catch (_) {
          completer.complete(null);
        }
      },
      onError: (_) {
        completer.complete(null);
      },
    );
    if (progress == null) continue;
    return completer.future;
  }

  return null;
}
