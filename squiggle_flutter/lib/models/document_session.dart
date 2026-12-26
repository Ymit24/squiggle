import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/brush_profile.dart';
import 'package:squiggle_flutter/models/camera.dart';

/// Document-local editor state. Canvas nodes never reference these profiles.
class DocumentSession {
  DocumentSession({
    Iterable<BrushProfile> brushes = const [],
    String? activeBrushId,
    Camera? camera,
  }) : brushes = List.of(brushes),
       activeBrushId = activeBrushId ?? BrushProfile.scratchId,
       camera = camera ?? Camera() {
    final ids = <String>{};
    this.brushes.removeWhere((brush) => !ids.add(brush.id));
    if (!this.brushes.any((brush) => brush.isScratch)) {
      this.brushes.insert(
        0,
        BrushProfile(id: BrushProfile.scratchId, name: 'Scratch'),
      );
    }
    scratch.name = 'Scratch';
    final scratchBrush = scratch;
    this.brushes
      ..remove(scratchBrush)
      ..insert(0, scratchBrush);
    if (!this.brushes.any((brush) => brush.id == this.activeBrushId)) {
      this.activeBrushId = BrushProfile.scratchId;
    }
  }

  factory DocumentSession.fromDataModel(data.DocumentSession raw) =>
      DocumentSession(
        brushes: raw.brushes.map(BrushProfile.fromDataModel),
        activeBrushId: raw.activeBrushId,
        camera: switch (raw.camera) {
          final view? => Camera.fromDataModel(view),
          null => null,
        },
      );

  static const maxBrushes = 9;
  final List<BrushProfile> brushes;
  String activeBrushId;

  /// Where this document was last viewed. Moving it is not an edit.
  final Camera camera;
  bool get canCreateBrush => brushes.length < maxBrushes;
  BrushProfile get scratch => brushes.firstWhere((brush) => brush.isScratch);
  BrushProfile get activeBrush =>
      brushes.firstWhere((brush) => brush.id == activeBrushId);

  data.DocumentSession toDataModel() => data.DocumentSession(
    brushes: brushes.map((brush) => brush.toDataModel()).toList(),
    activeBrushId: activeBrushId,
    camera: camera.toDataModel(),
  );
}
