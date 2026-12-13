/// A group's auto layout: its members are placed in a row, column or grid.
final class StackLayout {
  const StackLayout({
    required this.direction,
    required this.gap,
    required this.align,
    required this.columns,
  });

  factory StackLayout.fromJson(Map<String, dynamic> json) => StackLayout(
    direction: json['direction'] as String,
    gap: (json['gap'] as num).toDouble(),
    align: json['align'] as String,
    columns: json['columns'] as int,
  );

  /// `row`, `column` or `grid`.
  final String direction;
  final double gap;

  /// Cross-axis alignment: `start`, `center` or `end`.
  final String align;

  /// Columns per grid row.
  final int columns;

  @override
  int get hashCode => Object.hash(direction, gap, align, columns);

  Map<String, dynamic> toJson() => {
    'direction': direction,
    'gap': gap,
    'align': align,
    'columns': columns,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StackLayout &&
          direction == other.direction &&
          gap == other.gap &&
          align == other.align &&
          columns == other.columns;
}
