import 'package:data_models/data_models.dart' as data;

/// Hashes of every image referenced by [nodes].
///
/// Mirrors `FeatureKindImage.toDataModel`, which writes `type` and `imageId`.
Set<String> imageHashesIn(Iterable<data.Node> nodes) => {
  for (final node in nodes)
    if (node case data.Feature(:final content) when content['type'] == 'image')
      content['imageId'] as String,
};
