import 'package:data_models/src/brush_profile.dart';
import 'package:data_models/src/camera_view.dart';

/// Persisted editor preferences, independent of document content and undo.
class DocumentSession {
  const DocumentSession({
    this.brushes = const [],
    this.activeBrushId = 'scratch',
    this.camera = const CameraView(),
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
            : const CameraView(),
      );

  final List<BrushProfile> brushes;
  final String activeBrushId;

  /// Absent in documents saved before the camera was persisted.
  final CameraView camera;

  Map<String, dynamic> toJson() => {
    'activeBrushId': activeBrushId,
    'brushes': brushes.map((brush) => brush.toJson()).toList(),
    'camera': camera.toJson(),
  };
}
