part of 'feature_kind.dart';

/// How far a bound end may sit from its target, in world units, before it is
/// moved. Keeps rounding alone from counting as a change to the line.
const double _followTolerance = 1e-6;

final class FeatureKindPolyline extends FeatureKind
    with
        StrokeColorCapable,
        StrokeWidthCapable,
        StrokeTypeCapable,
        FillColorCapable,
        FillTypeCapable {
  FeatureKindPolyline(
    List<Offset> localPoints, {
    this.strokeColor = defaultFeatureStrokeColor,
    this.strokeWidth = defaultStrokeWidth,
    this.strokeType = StrokeType.solid,
    this.startEndCap = LineEndCap.rounded,
    this.endEndCap = LineEndCap.rounded,
    this.isClosed = false,
    this.fillColor = defaultFeatureFillColor,
    this.fillOpacity = defaultFillOpacity,
    this.fillType = FillType.solid,
    this.startBinding,
    this.endBinding,
  }) : localPoints = List.of(localPoints);

  factory FeatureKindPolyline.fromDataModel(Map<String, dynamic> content) =>
      FeatureKindPolyline(
        [
          for (final point in content['localPoints'] as List<dynamic>)
            _offsetFromDataModel(point),
        ],
        strokeColor: _colorFromDataModel(content, 'strokeColor'),
        strokeWidth: _doubleFromDataModel(content, 'strokeWidth'),
        strokeType: _strokeTypeFromDataModel(content),
        startEndCap: _endCapFromDataModel(content, 'startEndCap'),
        endEndCap: _endCapFromDataModel(content, 'endEndCap'),
        isClosed: content['isClosed'] as bool? ?? false,
        fillColor: content.containsKey('fillColor')
            ? _colorFromDataModel(content, 'fillColor')
            : defaultFeatureFillColor,
        fillOpacity: _fillOpacityFromDataModel(content),
        fillType: _fillTypeFromDataModel(content),
        startBinding: _bindingFromDataModel(content['startBinding']),
        endBinding: _bindingFromDataModel(content['endBinding']),
      );

  List<Offset> localPoints;
  @override
  Color strokeColor;

  @override
  double strokeWidth;

  @override
  StrokeType strokeType;
  LineEndCap startEndCap;
  LineEndCap endEndCap;

  /// Joins the last point back to the first and fills the enclosed area.
  /// The closing edge is implied, so [localPoints] never repeats the start.
  bool isClosed;

  @override
  Color fillColor;

  @override
  double fillOpacity;

  @override
  FillType fillType;

  /// What the first and last points are attached to. Only open lines have
  /// ends, so a closed shape has no bindings.
  NodeBinding? startBinding;
  NodeBinding? endBinding;

  @override
  Iterable<NodeId> get references => [
    ?startBinding?.targetId,
    ?endBinding?.targetId,
  ];

  /// Closing needs at least a triangle to enclose any area.
  bool get canClose => localPoints.length >= 3;

  bool get _hasArrows =>
      !isClosed &&
      (startEndCap == LineEndCap.arrow || endEndCap == LineEndCap.arrow);

  double get _hitRadius => strokeWidth / 2;

  double get _selectionTolerance => _hitRadius + kPolylineHitSlop;

  double get _boundsPadding {
    if (!_hasArrows) return _hitRadius;
    return math.max(
      _hitRadius,
      math.max(5.0, strokeWidth * 1.5) + _hitRadius / 2,
    );
  }

  double get _arrowLength => math.max(12.0, strokeWidth * 3);

  @override
  Map<String, dynamic> toDataModel() => {
    'type': 'polyline',
    'localPoints': [
      for (final point in localPoints) {'x': point.dx, 'y': point.dy},
    ],
    'strokeColor': strokeColor.toARGB32(),
    'strokeWidth': strokeWidth,
    'strokeType': strokeType.name,
    'startEndCap': startEndCap.name,
    'endEndCap': endEndCap.name,
    'isClosed': isClosed,
    'fillColor': fillColor.toARGB32(),
    'fillOpacity': fillOpacity,
    'fillType': fillType.name,
    'startBinding': ?startBinding?.toDataModel(),
    'endBinding': ?endBinding?.toDataModel(),
  };

  @override
  FeatureKindPolyline clone() => FeatureKindPolyline(
    localPoints,
    strokeColor: strokeColor,
    strokeWidth: strokeWidth,
    strokeType: strokeType,
    startEndCap: startEndCap,
    endEndCap: endEndCap,
    isClosed: isClosed,
    fillColor: fillColor,
    fillOpacity: fillOpacity,
    fillType: fillType,
    startBinding: startBinding,
    endBinding: endBinding,
  );

  void setGeometry(
    Feature feature, {
    required Offset origin,
    required List<Offset> localPoints,
  }) {
    feature.origin = origin;
    this.localPoints = List.of(localPoints);
    feature.size = feature.bounds().size;
  }

  void setClosed(Feature feature, bool value) {
    isClosed = value;
    if (value) startBinding = endBinding = null;
    // Arrow caps pad the bounds only while the line is open.
    feature.size = feature.bounds().size;
  }

  @override
  Iterable<FeatureAction> buildActions(Feature feature) => [
    if (canClose && isClosed)
      FeatureAction(
        key: 'openShape',
        label: 'Open Shape',
        icon: LucideIcons.spline,
        run: () => setClosed(feature, false),
      ),
    if (canClose && !isClosed)
      FeatureAction(
        key: 'closeShape',
        label: 'Close Shape',
        icon: LucideIcons.pentagon,
        run: () => setClosed(feature, true),
      ),
  ];

  /// Where each point appears in the world, rotation included.
  List<Offset> vertices(Feature feature) {
    final frame = feature.frame();
    return [
      for (final point in worldPoints(feature.origin, localPoints))
        frame.toWorld(point),
    ];
  }

  /// Moves point [pointIndex] to [worldPosition] as drawn; the others stay put.
  void setPoint(Feature feature, int pointIndex, Offset worldPosition) {
    final points = worldPoints(feature.origin, localPoints);
    if (pointIndex < 0 || pointIndex >= points.length) return;

    points[pointIndex] = feature.frame().toLocal(worldPosition);
    feature.editFrame(
      () => setGeometry(
        feature,
        origin: points.first,
        localPoints: localPointsFromWorld(points, points.first),
      ),
    );
  }

  @override
  void remapReferences(NodeId? Function(NodeId id) remap) {
    NodeBinding? remapped(NodeBinding? binding) => switch (binding) {
      NodeBinding(:final targetId) => switch (remap(targetId)) {
        final id? => NodeBinding(id),
        null => null,
      },
      null => null,
    };
    startBinding = remapped(startBinding);
    endBinding = remapped(endBinding);
  }

  /// Moves bound ends onto their targets, and unbinds ends whose target is
  /// gone or can no longer be bound to. Those ends stay where they are.
  @override
  void followReferences(Feature feature, Document document) {
    Feature? target(NodeId? id) => switch (document.featureById(id ?? noId)) {
      final feature? when canBindTo(feature) => feature,
      _ => null,
    };
    remapReferences((id) => target(id)?.id);
    if (references.isEmpty || localPoints.length < 2) return;

    final points = vertices(feature);
    final resolved = resolveBoundEnds(
      points,
      start: target(startBinding?.targetId),
      end: target(endBinding?.targetId),
    );
    for (final index in [0, points.length - 1]) {
      if ((resolved[index] - points[index]).distance > _followTolerance) {
        setPoint(feature, index, resolved[index]);
      }
    }
  }

  @override
  Offset outlinePointToward(Feature feature, Offset localPoint) => isClosed
      ? polygonOutlinePointToward(
          _segments(worldPoints(feature.origin, localPoints)),
          boundsFor(feature).center,
          localPoint,
        )
      : super.outlinePointToward(feature, localPoint);

  @override
  Rect boundsFor(Feature feature) {
    if (localPoints.isEmpty) {
      return super.boundsFor(feature);
    }

    return envelopeOfPoints(
      worldPoints(feature.origin, localPoints),
      strokePadding: _boundsPadding,
    );
  }

  @override
  bool hitTest(Feature feature, Offset localPoint) {
    if (localPoints.length < 2) {
      return false;
    }

    final points = worldPoints(feature.origin, localPoints);
    final onStroke = _segments(points).any(
      (segment) =>
          distanceToSegment(localPoint, segment.$1, segment.$2) <=
          _selectionTolerance,
    );
    if (onStroke) return true;
    if (isClosed && hasVisibleFill) {
      return _pathFor(feature).contains(localPoint);
    }
    return _arrowPaths(points).any((path) => path.contains(localPoint));
  }

  @override
  bool intersectsRect(Feature feature, Rect rect) {
    if (localPoints.length < 2) {
      return false;
    }

    final padded = rect.inflate(_selectionTolerance);
    final crossesEdge = _segments(
      vertices(feature),
    ).any((segment) => segmentIntersectsRect(segment.$1, segment.$2, padded));
    // A rect drawn entirely inside a closed shape crosses no edge.
    return crossesEdge ||
        isClosed &&
            _pathFor(feature).contains(feature.frame().toLocal(rect.center));
  }

  @override
  void applyBounds(Feature feature, Rect bounds) {
    final oldBounds = boundsFor(feature);
    final oldCenterlineBounds = oldBounds.deflate(_boundsPadding);
    final newCenterlineBounds = bounds.deflate(_boundsPadding);
    final scaledLocalPoints = localPoints.map((local) {
      final world = feature.origin + local;
      final nx = oldCenterlineBounds.width == 0
          ? 0.0
          : (world.dx - oldCenterlineBounds.left) / oldCenterlineBounds.width;
      final ny = oldCenterlineBounds.height == 0
          ? 0.0
          : (world.dy - oldCenterlineBounds.top) / oldCenterlineBounds.height;
      final newWorld = Offset(
        newCenterlineBounds.left + nx * newCenterlineBounds.width,
        newCenterlineBounds.top + ny * newCenterlineBounds.height,
      );
      return newWorld - bounds.topLeft;
    }).toList();

    feature.setBounds(bounds);
    localPoints = scaledLocalPoints;
  }

  @override
  void paint(
    Feature feature,
    Canvas canvas,
    ImageRepository imageRepository, {
    Brightness brightness = Brightness.dark,
  }) {
    if (localPoints.length < 2) {
      return;
    }

    final path = _pathFor(feature);
    if (isClosed) {
      paintFill(
        canvas,
        path,
        Paint()..color = resolveDocumentFillColor(fillPaintColor, brightness),
        fillType,
      );
    }

    if (hasVisibleStroke) {
      paintStroke(
        canvas,
        path,
        Paint()
          ..color = resolveDocumentStrokeColor(strokeColor, brightness)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
        strokeType,
      );
      if (_hasArrows) _paintArrowHeads(canvas, feature);
    }
  }

  /// Without a [feature] these fields describe brushes for any line, so both
  /// the open-only end caps and the closed-only fill are offered.
  @override
  Iterable<InspectorField> buildInspectorFields({Feature? feature}) {
    final showsFill = feature == null || isClosed;
    final showsEndCaps = feature == null || !isClosed;
    return [
      InspectorColorField(
        fieldKey: 'strokeColor',
        label: 'Stroke Color',
        value: strokeColor,
        onColorChanged: (color) {
          strokeColor = color;
        },
      ),
      InspectorStrokeTypeField(
        fieldKey: 'strokeType',
        label: 'Stroke Type',
        value: strokeType,
        onTypeChanged: (type) => strokeType = type,
      ),
      InspectorWidthField(
        fieldKey: 'strokeWidth',
        label: 'Stroke Width',
        value: strokeWidth,
        onWidthChanged: (width) {
          strokeWidth = width;
        },
      ),
      if (showsFill) ...[
        InspectorColorField(
          fieldKey: 'fillColor',
          label: 'Fill Color',
          value: fillColor,
          preset: InspectorColorPreset.fill,
          onColorChanged: (color) => fillColor = color,
        ),
        InspectorFillTypeField(
          fieldKey: 'fillType',
          label: 'Fill Type',
          value: fillType,
          onTypeChanged: (type) => fillType = type,
        ),
        _fillOpacityField(this),
      ],
      if (showsEndCaps) ...[
        InspectorEndCapField(
          fieldKey: 'startEndCap',
          label: 'Start End Cap',
          isStart: true,
          value: startEndCap,
          onEndCapChanged: (endCap) {
            startEndCap = endCap;
          },
        ),
        InspectorEndCapField(
          fieldKey: 'endEndCap',
          label: 'End End Cap',
          isStart: false,
          value: endEndCap,
          onEndCapChanged: (endCap) {
            endEndCap = endCap;
          },
        ),
      ],
    ];
  }

  static NodeBinding? _bindingFromDataModel(Object? raw) => raw == null
      ? null
      : NodeBinding.fromDataModel(Map<String, dynamic>.from(raw as Map));

  static LineEndCap _endCapFromDataModel(
    Map<String, dynamic> content,
    String key,
  ) => decodeStyleEnum(
    content[key],
    LineEndCap.values,
    fallback: LineEndCap.rounded,
  );

  Iterable<(Offset, Offset)> _segments(List<Offset> points) sync* {
    for (var i = 0; i < points.length - 1; i++) {
      yield (points[i], points[i + 1]);
    }
    if (isClosed && points.length > 2) yield (points.last, points.first);
  }

  Path _pathFor(Feature feature) {
    final path = Path();
    if (localPoints.isEmpty) {
      return path;
    }

    final points = worldPoints(feature.origin, localPoints);
    if (isClosed) return path..addPolygon(points, true);
    if (startEndCap == LineEndCap.arrow) {
      final direction = _endpointDirection(points, fromStart: true);
      if (direction != null) {
        points[0] -= direction * _arrowLength;
      }
    }
    if (endEndCap == LineEndCap.arrow) {
      final direction = _endpointDirection(points, fromStart: false);
      if (direction != null) {
        points[points.length - 1] -= direction * _arrowLength;
      }
    }

    final first = points.first;
    path.moveTo(first.dx, first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path;
  }

  Iterable<Path> _arrowPaths(List<Offset> points) sync* {
    if (isClosed) return;
    if (startEndCap == LineEndCap.arrow) {
      final direction = _endpointDirection(points, fromStart: true);
      if (direction != null) yield _arrowPath(points.first, direction);
    }
    if (endEndCap == LineEndCap.arrow) {
      final direction = _endpointDirection(points, fromStart: false);
      if (direction != null) yield _arrowPath(points.last, direction);
    }
  }

  Offset? _endpointDirection(List<Offset> points, {required bool fromStart}) {
    final tip = fromStart ? points.first : points.last;
    final candidates = fromStart ? points.skip(1) : points.reversed.skip(1);
    for (final point in candidates) {
      final delta = tip - point;
      if (delta.distanceSquared > 0) return delta / delta.distance;
    }
    return null;
  }

  Path _arrowPath(Offset tip, Offset direction) {
    final halfWidth = math.max(5.0, strokeWidth * 1.5);
    final base = tip - direction * _arrowLength;
    final normal = Offset(-direction.dy, direction.dx) * halfWidth;
    final upper = base + normal;
    final lower = base - normal;
    final cornerRadius = math.min(4.0, strokeWidth / 2);
    final tipUpper = _pointToward(tip, upper, cornerRadius);
    final upperTip = _pointToward(upper, tip, cornerRadius);
    final upperLower = _pointToward(upper, lower, cornerRadius);
    final lowerUpper = _pointToward(lower, upper, cornerRadius);
    final lowerTip = _pointToward(lower, tip, cornerRadius);
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(tip.dx, tip.dy, tipUpper.dx, tipUpper.dy)
      ..lineTo(upperTip.dx, upperTip.dy)
      ..quadraticBezierTo(upper.dx, upper.dy, upperLower.dx, upperLower.dy)
      ..lineTo(lowerUpper.dx, lowerUpper.dy)
      ..quadraticBezierTo(lower.dx, lower.dy, lowerTip.dx, lowerTip.dy)
      ..quadraticBezierTo(tip.dx, tip.dy, tip.dx, tip.dy)
      ..close();
  }

  Offset _pointToward(Offset from, Offset to, double distance) {
    final delta = to - from;
    return from + delta / delta.distance * math.min(distance, delta.distance);
  }

  void _paintArrowHeads(Canvas canvas, Feature feature) {
    final points = worldPoints(feature.origin, localPoints);
    for (final arrow in _arrowPaths(points)) {
      canvas.drawPath(arrow, Paint()..color = strokeColor);
    }
  }
}
