import 'dart:ui';

/// Decoded images by id, as painting needs them.
abstract interface class ImageSource {
  /// The image, or null while it is not loaded.
  Image? getCached(String imageId);

  /// Starts loading an image that is not loaded yet.
  void requestImage(String imageId);
}
