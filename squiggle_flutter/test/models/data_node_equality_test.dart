import 'package:data_models/data_models.dart' as data;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('features use deep value equality', () {
    final first = _feature(1);
    final equal = _feature(1);
    final changed = _feature(1, strokeWidth: 3);

    expect(first, equal);
    expect(first.hashCode, equal.hashCode);
    expect(first, isNot(changed));
  });

  test('groups and group membership use value equality', () {
    const first = data.Group(id: 1, groupId: 2, name: 'Legend');
    const equal = data.Group(id: 1, groupId: 2, name: 'Legend');

    expect(first, equal);
    expect(first.hashCode, equal.hashCode);
    expect(first, isNot(const data.Group(id: 1, name: 'Legend')));
    expect(_feature(1), isNot(_feature(1, groupId: 4)));
  });
}

data.Feature _feature(int id, {double strokeWidth = 2, int? groupId}) =>
    data.Feature(
      id: id,
      groupId: groupId,
      originX: 10,
      originY: 20,
      width: 100,
      height: 80,
      content: {
        'type': 'rectangle',
        'style': {
          'strokeWidth': strokeWidth,
          'dash': ['solid'],
        },
      },
    );
