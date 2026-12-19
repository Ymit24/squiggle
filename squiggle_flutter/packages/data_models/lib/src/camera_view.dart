/// Where the editor camera looked: its world-space top-left, zoom, and the
/// screen size of the viewport it was shown in (zero if never shown).
class CameraView {
  const CameraView({
    this.x = 0,
    this.y = 0,
    this.zoom = 1,
    this.width = 0,
    this.height = 0,
  });

  factory CameraView.fromJson(Map<String, dynamic> json) => CameraView(
    x: _double(json['x'], 0),
    y: _double(json['y'], 0),
    zoom: _double(json['zoom'], 1),
    width: _double(json['width'], 0),
    height: _double(json['height'], 0),
  );

  final double x;
  final double y;
  final double zoom;
  final double width;
  final double height;

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'zoom': zoom,
    'width': width,
    'height': height,
  };

  static double _double(Object? value, double fallback) =>
      (value as num?)?.toDouble() ?? fallback;
}
