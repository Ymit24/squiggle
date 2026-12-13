import 'dart:math' as math;
import 'dart:ui';

import 'package:data_models/data_models.dart' as data;

enum StackDirection { row, column, grid }

enum StackAlign { start, center, end }

/// A group's auto layout: members are placed in a row, column or grid of
/// uniform cells, [gap] apart, starting at the stack's top-left.
///
/// Members keep their order by current position along the main axis (reading
/// order for grids), so dragging a member past another reorders it.
class StackLayout {
  const StackLayout({
    this.direction = StackDirection.column,
    this.gap = 16,
    this.align = StackAlign.start,
    this.columns = 2,
  });

  factory StackLayout.fromDataModel(data.StackLayout raw) => StackLayout(
    direction: StackDirection.values.asNameMap()[raw.direction]!,
    gap: raw.gap,
    align: StackAlign.values.asNameMap()[raw.align]!,
    columns: raw.columns,
  );

  final StackDirection direction;
  final double gap;

  /// Cross-axis alignment, or alignment within each cell of a grid.
  final StackAlign align;

  /// Columns per grid row.
  final int columns;

  @override
  int get hashCode => Object.hash(direction, gap, align, columns);

  @override
  bool operator ==(Object other) =>
      other is StackLayout &&
      direction == other.direction &&
      gap == other.gap &&
      align == other.align &&
      columns == other.columns;

  data.StackLayout toDataModel() => data.StackLayout(
    direction: direction.name,
    gap: gap,
    align: align.name,
    columns: columns,
  );

  StackLayout copyWith({
    StackDirection? direction,
    double? gap,
    StackAlign? align,
    int? columns,
  }) => StackLayout(
    direction: direction ?? this.direction,
    gap: gap ?? this.gap,
    align: align ?? this.align,
    columns: columns ?? this.columns,
  );

  /// How far to move each of [units] so the stack starts at [anchor].
  List<Offset> deltas(List<Rect> units, Offset anchor) {
    if (units.isEmpty) return const [];
    final cell = Size(
      units.map((rect) => rect.width).reduce(math.max),
      units.map((rect) => rect.height).reduce(math.max),
    );
    final deltas = List.filled(units.length, Offset.zero);
    var cursor = 0.0;
    for (final (slot, index) in _order(units, anchor, cell).indexed) {
      final rect = units[index];
      final free = Offset(cell.width - rect.width, cell.height - rect.height);
      final target = switch (direction) {
        StackDirection.row => Offset(cursor, _aligned(free.dy)),
        StackDirection.column => Offset(_aligned(free.dx), cursor),
        StackDirection.grid => Offset(
          (slot % columns) * (cell.width + gap) + _aligned(free.dx),
          (slot ~/ columns) * (cell.height + gap) + _aligned(free.dy),
        ),
      };
      cursor +=
          (direction == StackDirection.column ? rect.height : rect.width) + gap;
      deltas[index] = anchor + target - rect.topLeft;
    }
    return deltas;
  }

  double _aligned(double free) => switch (align) {
    StackAlign.start => 0,
    StackAlign.center => free / 2,
    StackAlign.end => free,
  };

  /// Unit indices in stack order; ties keep the given order.
  List<int> _order(List<Rect> units, Offset anchor, Size cell) {
    int row(Rect rect) =>
        ((rect.center.dy - anchor.dy) / (cell.height + gap)).floor();
    int compare(int a, int b) {
      final (ra, rb) = (units[a], units[b]);
      return switch (direction) {
        StackDirection.row => ra.center.dx.compareTo(rb.center.dx),
        StackDirection.column => ra.center.dy.compareTo(rb.center.dy),
        StackDirection.grid =>
          row(ra) != row(rb)
              ? row(ra).compareTo(row(rb))
              : ra.center.dx.compareTo(rb.center.dx),
      };
    }

    return List.generate(units.length, (index) => index)..sort(
      (a, b) => switch (compare(a, b)) {
        0 => a.compareTo(b),
        final order => order,
      },
    );
  }
}
