import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/database/daos/images_dao.dart';

/// Result of importing a clipboard image into app storage.
class ImportedImage {
  const ImportedImage({required this.imageId, required this.intrinsicSize});

  final String imageId;
  final Size intrinsicSize;
}

/// Decodes stored images lazily and caches them for canvas rendering.
///
/// An image id is the sha256 hex digest of its PNG bytes, so importing the
/// same image twice yields one id and one stored row. Bytes live in the
/// database ([ImagesDao]); without one the repository can still decode and
/// cache, but cannot store or load images.
class ImageRepository {
  ImageRepository({ImagesDao? images, this.maxDecodeDimension})
    : _images = images; // ignore: prefer_initializing_formals

  /// Longest side images are decoded at, or null to keep their full size.
  final int? maxDecodeDimension;

  final ImagesDao? _images;
  final Map<String, ui.Image> _cache = {};
  final Map<String, Future<ui.Image?>> _loading = {};
  final StreamController<void> _repaintController =
      StreamController<void>.broadcast();

  final ValueNotifier<int> _decodedImages = ValueNotifier(0);

  Stream<void> get repaintStream => _repaintController.stream;

  /// Notifies whenever a requested image becomes available.
  Listenable get decodedImages => _decodedImages;

  /// A separate cache of small copies of the same stored images, for
  /// thumbnails. The caller disposes it.
  ImageRepository thumbnails() =>
      ImageRepository(images: _images, maxDecodeDimension: 256);

  ui.Image? getCached(String imageId) => _cache[imageId];

  void requestImage(String imageId) {
    if (_cache.containsKey(imageId) || _loading.containsKey(imageId)) {
      return;
    }

    _loading[imageId] = _loadImage(imageId).then((image) {
      _loading.remove(imageId);
      if (_repaintController.isClosed) {
        image?.dispose();
        return null;
      }
      if (image != null) {
        _cache[imageId] = image;
        _repaintController.add(null);
        _decodedImages.value++;
      }
      return image;
    });
  }

  Future<Uint8List?> readPngBytes(String imageId) async =>
      _images?.bytes(imageId);

  /// Stores [bytes] and caches the decoded image under the content-hash id.
  ///
  /// Importing bytes that are already stored returns the same id.
  Future<ImportedImage?> importPngBytes(Uint8List bytes) async {
    final decoded = await _decodeImage(bytes);
    if (decoded == null) {
      return null;
    }

    final images = _images;
    if (images == null) {
      decoded.image.dispose();
      throw StateError('ImageRepository has no database to store images in.');
    }

    // Awaited before the caller creates a node referencing the id, because
    // saving a document that references a missing image fails.
    final imageId = sha256.convert(bytes).toString();
    await images.insertIfAbsent(imageId, bytes);
    final cached = _cache[imageId];
    if (cached == null) {
      _cache[imageId] = decoded.image;
    } else {
      decoded.image.dispose();
    }

    return ImportedImage(imageId: imageId, intrinsicSize: decoded.size);
  }

  void dispose() {
    for (final image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
    _repaintController.close();
    _decodedImages.dispose();
  }

  Future<ui.Image?> _loadImage(String imageId) async {
    final bytes = await readPngBytes(imageId);
    if (bytes == null) {
      return null;
    }

    final decoded = await _decodeImage(bytes);
    return decoded?.image;
  }

  Future<({ui.Image image, Size size})?> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: _decodeSize,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    return (
      image: image,
      size: Size(image.width.toDouble(), image.height.toDouble()),
    );
  }

  ui.TargetImageSize _decodeSize(int width, int height) {
    final limit = maxDecodeDimension;
    if (limit == null || math.max(width, height) <= limit) {
      return const ui.TargetImageSize();
    }
    return width >= height
        ? ui.TargetImageSize(width: limit)
        : ui.TargetImageSize(height: limit);
  }
}

/// Scales very large pasted images down to a reasonable canvas size.
Size clampImageWorldSize(Size intrinsicSize, {double maxDimension = 1024}) {
  final width = intrinsicSize.width;
  final height = intrinsicSize.height;
  if (width <= 0 || height <= 0) {
    return const Size(256, 256);
  }
  if (width <= maxDimension && height <= maxDimension) {
    return intrinsicSize;
  }

  final scale = maxDimension / math.max(width, height);
  return Size(width * scale, height * scale);
}
