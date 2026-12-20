import 'package:data_models/src/brush_profile.dart';
import 'package:data_models/src/camera_view.dart';

/// Persisted editor preferences, independent of document content and undo.
class DocumentSession {
  const DocumentSession({
    this.brushes = const [],
    this.activeBrushId = 'scratch',
    this.camera,
  });

  factory DocumentSession.fromJson(Map<String, dynamic> json) =>
      DocumentSession(
        brushes: [
          for (final brush in json['brushes'] as List<dynamic>? ?? [])
            BrushProfile.fromJson(brush as Map<String, dynamic>),
        ],
        activeBrushId: json['activeBrushId'] as String? ?? 'scratch',
        camera: json['camera'] is Map<String, dynamic>
            ? CameraView.fromJson(json['camera'] as Map<String, dynamic>)
            : null,
      );

  final List<BrushProfile> brushes;
  final String activeBrushId;

  /// Where the document was last viewed, or null if that was never stored.
  /// Kept outside the body, so [toJson] leaves it out; [fromJson] still reads
  /// it from bodies that were saved with one.
  final CameraView? camera;

  Map<String, dynamic> toJson() => {
    'activeBrushId': activeBrushId,
    'brushes': brushes.map((brush) => brush.toJson()).toList(),
  };
}
