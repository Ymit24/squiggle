/// Converts version 2's nested node JSON, where groups held their children
/// and children were positioned relative to them, into flat `nodes` in paint
/// order with world-space origins plus `groups` records the nodes point at.
Map<String, List<Map<String, dynamic>>> flattenNestedGroups(
  List<dynamic> nested,
) {
  final flat = {
    'nodes': <Map<String, dynamic>>[],
    'groups': <Map<String, dynamic>>[],
  };
  _flatten(nested, null, 0, 0, flat);
  return flat;
}

void _flatten(
  List<dynamic> children,
  int? groupId,
  double dx,
  double dy,
  Map<String, List<Map<String, dynamic>>> flat,
) {
  for (final child in children.cast<Map<String, dynamic>>()) {
    final x = (child['originX'] as num).toDouble() + dx;
    final y = (child['originY'] as num).toDouble() + dy;
    if (child['type'] != 'group') {
      flat['nodes']!.add({
        ...child,
        'originX': x,
        'originY': y,
        'groupId': ?groupId,
      });
      continue;
    }
    final id = child['id'] as int;
    flat['groups']!.add({'id': id, 'groupId': ?groupId});
    _flatten(child['children'] as List<dynamic>, id, x, y, flat);
  }
}
