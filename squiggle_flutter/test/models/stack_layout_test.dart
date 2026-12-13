import 'dart:ui';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';

/// Where each unit lands after applying [layout].
List<Offset> _solved(StackLayout layout, List<Rect> units, Offset anchor) => [
  for (final (index, delta) in layout.deltas(units, anchor).indexed)
    units[index].topLeft + delta,
];

void main() {
  const units = [
    Rect.fromLTWH(0, 0, 40, 20),
    Rect.fromLTWH(100, 50, 20, 40),
    Rect.fromLTWH(300, 10, 30, 30),
  ];

  test('rows place units left to right, aligned across', () {
    const layout = StackLayout(direction: StackDirection.row, gap: 10);
    expect(_solved(layout, units, Offset.zero), const [
      Offset(0, 0),
      Offset(50, 0),
      Offset(80, 0),
    ]);
    expect(
      _solved(layout.copyWith(align: StackAlign.center), units, Offset.zero),
      const [Offset(0, 10), Offset(50, 0), Offset(80, 5)],
    );
    expect(
      _solved(layout.copyWith(align: StackAlign.end), units, Offset.zero),
      const [Offset(0, 20), Offset(50, 0), Offset(80, 10)],
    );
  });

  test('columns place units top to bottom from the anchor', () {
    const layout = StackLayout(gap: 4);
    // By vertical center: the first unit, then the third, then the second.
    expect(_solved(layout, units, const Offset(5, 5)), const [
      Offset(5, 5),
      Offset(5, 63),
      Offset(5, 29),
    ]);
  });

  test('units keep their order by position along the main axis', () {
    const layout = StackLayout(direction: StackDirection.row);
    final moved = [units[0].shift(const Offset(200, 0)), units[1], units[2]];
    expect(_solved(layout, moved, Offset.zero), const [
      Offset(36, 0),
      Offset(0, 0),
      Offset(92, 0),
    ]);
    // Equal positions keep the given order.
    final stacked = List.filled(2, const Rect.fromLTWH(0, 0, 10, 10));
    expect(_solved(layout, stacked, Offset.zero), const [
      Offset(0, 0),
      Offset(26, 0),
    ]);
  });

  test('grids fill uniform cells in reading order', () {
    const layout = StackLayout(
      direction: StackDirection.grid,
      gap: 10,
      columns: 2,
    );
    final cells = [
      for (var i = 0; i < 3; i++) Rect.fromLTWH(i * 50.0, 0, 40, 40 - i * 10),
    ];
    expect(_solved(layout, cells, Offset.zero), const [
      Offset(0, 0),
      Offset(50, 0),
      Offset(0, 50),
    ]);
    expect(
      _solved(layout.copyWith(align: StackAlign.center), cells, Offset.zero),
      const [Offset(0, 0), Offset(50, 5), Offset(0, 60)],
    );
  });

  test('round-trips through the data model and JSON', () {
    const layout = StackLayout(
      direction: StackDirection.grid,
      gap: 12,
      align: StackAlign.end,
      columns: 3,
    );
    final json = layout.toDataModel().toJson();
    expect(StackLayout.fromDataModel(data.StackLayout.fromJson(json)), layout);
    final group = data.Group(id: 1, layout: layout.toDataModel());
    expect(data.Group.fromJson(group.toJson()), group);
    expect(data.Group.fromJson({'id': 1}).layout, isNull);
  });
}
