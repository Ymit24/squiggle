/// Where the editor camera looked: its world-space top-left and zoom.
class CameraView {
  const CameraView({this.x = 0, this.y = 0, this.zoom = 1});

  factory CameraView.fromJson(Map<String, dynamic> json) => CameraView(
    x: (json['x'] as num?)?.toDouble() ?? 0,
    y: (json['y'] as num?)?.toDouble() ?? 0,
    zoom: (json['zoom'] as num?)?.toDouble() ?? 1,
  );

  final double x;
  final double y;
  final double zoom;

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'zoom': zoom};
}
