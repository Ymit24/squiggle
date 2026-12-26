import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:data_models/data_models.dart' as data;
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document_session.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/rotated_rect.dart';

/// Editable document: a flat, paint-ordered list of world-space nodes plus
/// the group records they belong to.
///
/// Nodes and groups share one id space. Grouping is membership only: a node's
/// `groupId` never changes how it is positioned or painted. Every group's
/// nodes are kept contiguous in paint order by [normalize].
///
/// Undo/redo bookkeeping lives in the editor's history layer.
class Document {
  Document({this.name = 'Untitled', NodeId? nextId, DocumentSession? session})
    : _nextId = nextId ?? NodeId.newId(1),
      session = session ?? DocumentSession();

  factory Document.fromFeatures(List<Feature> features) {
    final doc = Document();
    doc.addNodes(features);
    return doc;
  }

  factory Document.fromDataModel(data.Document raw) {
    final document = Document(
      name: raw.name,
      session: DocumentSession.fromDataModel(raw.session),
    );
    raw.groups.map(Group.fromDataModel).forEach(document.addGroup);
    document.addNodes(raw.nodes.map(Node.fromDataModel));
    document.repair();
    if (raw.session.camera == null) document._showContent();
    return document;
  }

  String name;
  DocumentSession session;

  /// Draws new ids at random instead of counting up, so that people editing
  /// copies of this document at once don't create the same id.
  bool randomIds = false;

  final List<Node> _nodes = [];
  final Map<NodeId, Node> _nodesById = {};
  final Map<NodeId, Group> _groups = {};

  NodeId _nextId;

  /// Every node in paint order.
  late final List<Node> nodes = UnmodifiableListView(_nodes);

  Iterable<Group> get groups => _groups.values;

  int get nextId => _nextId.value;

  data.Document toDataModel() => data.Document(
    name: name,
    session: session.toDataModel(),
    nodes: [for (final node in _nodes) node.toDataModel()],
    groups: [for (final group in groups) group.toDataModel()],
  );

  NodeId generateId() {
    if (randomIds) return _randomId();
    final id = _nextId;
    _nextId = NodeId.newId(_nextId.value + 1);
    return id;
  }

  Node? nodeById(NodeId id) => _nodesById[id];

  /// Returns the node with [id], or throws if it is not in this document.
  Node requireNodeById(NodeId id) {
    return _nodesById[id] ??
        (throw StateError('Node with id ${id.value} does not exist'));
  }

  Feature? featureById(NodeId id) {
    final node = _nodesById[id];
    return node is Feature ? node : null;
  }

  Group? groupById(NodeId id) => _groups[id];

  /// Whether [id] names a node or a group in this document.
  bool contains(NodeId id) =>
      _nodesById.containsKey(id) || _groups.containsKey(id);

  /// Top-most node whose geometry contains [worldPoint], if any.
  Node? nodeAtPoint(Offset worldPoint) {
    for (final node in _nodes.reversed) {
      if (node.hitTest(worldPoint)) return node;
    }
    return null;
  }

  /// Adds [node] at paint [index] (default: on top), assigning an id when it
  /// has [noId]. Returns the added node.
  T addNode<T extends Node>(T node, {int? index}) {
    node.id = _claimId(node.id);
    _nodes.insert(index ?? _nodes.length, node);
    _nodesById[node.id] = node;
    return node;
  }

  void addNodes(Iterable<Node> nodes) => nodes.forEach(addNode);

  /// Adds [group], assigning an id when it has [noId].
  Group addGroup(Group group) {
    group.id = _claimId(group.id);
    _groups[group.id] = group;
    return group;
  }

  /// Removes nodes and groups by id; a group takes everything inside it.
  void removeAll(Iterable<NodeId> ids) {
    final targets = ids.toSet();
    if (targets.isEmpty) return;
    bool removed(NodeId id) =>
        targets.contains(id) ||
        ancestorsOf(id).any((group) => targets.contains(group.id));
    // Decide everything before removing records that ancestry walks through.
    final nodes = _nodes.where((node) => removed(node.id)).toSet();
    final groups = _groups.keys.where(removed).toList();
    _nodes.removeWhere(nodes.contains);
    for (final node in nodes) {
      _nodesById.remove(node.id);
    }
    groups.forEach(_groups.remove);
  }

  /// Removes one node record and nothing else; history replay only.
  void removeNode(NodeId id) {
    final node = _nodesById.remove(id);
    if (node != null) _nodes.remove(node);
  }

  /// Removes one group record and nothing else; history replay only.
  void removeGroup(NodeId id) => _groups.remove(id);

  /// Sets the paint order; [ids] must name every node exactly once.
  void reorder(Iterable<NodeId> ids) {
    final order = ids.toList();
    if (order.length != _nodes.length ||
        order.toSet().length != order.length ||
        !order.every(_nodesById.containsKey)) {
      throw ArgumentError('Order must contain every node exactly once');
    }
    _nodes
      ..clear()
      ..addAll(order.map((id) => _nodesById[id]!));
  }

  /// Puts the nodes named in [ids] in that order. Ids no longer here are
  /// skipped, and nodes it doesn't name stay on top.
  void restoreOrder(Iterable<NodeId> ids) {
    final listed = {for (final id in ids) ?_nodesById[id]};
    final rest = _nodes.where((node) => !listed.contains(node)).toList();
    _nodes
      ..clear()
      ..addAll(listed)
      ..addAll(rest);
  }

  /// Restores the grouping rules after records were set one by one.
  void repair() {
    _repairGroups();
    normalize();
  }

  /// The group directly containing node or group [id], if any.
  NodeId? groupIdOf(NodeId id) =>
      _nodesById[id]?.groupId ?? _groups[id]?.groupId;

  /// The groups around node or group [id], innermost first.
  Iterable<Group> ancestorsOf(NodeId id) sync* {
    var current = groupIdOf(id);
    while (current != null) {
      final group = _groups[current];
      if (group == null) return;
      yield group;
      current = group.groupId;
    }
  }

  /// Whether [id] is [scope] or lies inside it; everything lies inside the
  /// root (`null`) scope.
  bool isWithin(NodeId id, NodeId? scope) =>
      scope == null || id == scope || ancestorsOf(id).any((g) => g.id == scope);

  /// Which direct member of [scope] contains [id] (possibly [id] itself), or
  /// null when [id] lies outside [scope].
  NodeId? memberOf(NodeId id, NodeId? scope) {
    var current = id;
    while (true) {
      final parent = groupIdOf(current);
      if (parent == scope) return current;
      if (parent == null) return null;
      current = parent;
    }
  }

  /// [scope]'s direct members, nodes and groups, in paint order.
  List<NodeId> membersOf(NodeId? scope) =>
      {for (final node in _nodes) ?memberOf(node.id, scope)}.toList();

  /// Node [id] itself, or every node inside group [id], in paint order.
  List<Node> nodesIn(NodeId id) => switch (_nodesById[id]) {
    final node? => [node],
    null when _groups.containsKey(id) => [
      for (final node in _nodes)
        if (isWithin(node.id, id)) node,
    ],
    null => const [],
  };

  /// Bounds of node [id] or of everything in group [id].
  Rect boundsOf(NodeId id) => Node.boundsOf(nodesIn(id));

  /// The frame selection chrome draws around node [id] or group [id].
  RotatedRect frameOf(NodeId id) => Node.frameOf(nodesIn(id));

  /// The innermost group holding every one of [ids], if any.
  NodeId? commonGroupOf(Iterable<NodeId> ids) {
    for (final group in ancestorsOf(ids.first)) {
      if (ids.every((id) => isWithin(id, group.id))) return group.id;
    }
    return null;
  }

  /// Paint index just above everything in [scope], where new members of
  /// [scope] go so its nodes stay contiguous.
  int insertionIndexIn(NodeId? scope) {
    if (scope == null) return _nodes.length;
    final last = _nodes.lastIndexWhere((node) => isWithin(node.id, scope));
    return last + 1;
  }

  /// Dissolves groups with fewer than two members and makes every group's
  /// nodes contiguous in paint order. Each member keeps its place among its
  /// siblings, ranked by its top-most node, so a new group lands where its
  /// top-most member was. [beforeRegroup] sees each node before it moves to
  /// another group.
  void normalize({void Function(Node node)? beforeRegroup}) {
    _dissolveSmallGroups(beforeRegroup);
    final topmost = <NodeId, int>{};
    for (final (index, node) in _nodes.indexed) {
      topmost[node.id] = index;
      for (final group in ancestorsOf(node.id)) {
        topmost[group.id] = index;
      }
    }

    final children = <NodeId?, List<NodeId>>{};
    for (final id in topmost.keys) {
      (children[groupIdOf(id)] ??= []).add(id);
    }
    List<Node> inOrder(NodeId? scope) => [
      for (final id
          in (children[scope] ?? [])
            ..sort((a, b) => topmost[a]!.compareTo(topmost[b]!)))
        ...switch (_nodesById[id]) {
          final node? => [node],
          null => inOrder(id),
        },
    ];

    final ordered = inOrder(null);
    _nodes
      ..clear()
      ..addAll(ordered);
  }

  /// Replaces this document's contents with a copy of [other].
  void replaceFrom(Document other) {
    _nodes.clear();
    _nodesById.clear();
    _groups.clear();
    _nextId = other._nextId;
    other.groups.map((group) => group.copyWith()).forEach(addGroup);
    addNodes(other.nodes.map((node) => node.copyWith()));
    name = other.name;
    session = DocumentSession.fromDataModel(other.session.toDataModel());
  }

  /// Points the camera at the node nearest the middle of the content. The
  /// middle itself may be empty, for example between two clusters.
  void _showContent() {
    if (_nodes.isEmpty) return;
    final middle =
        _nodes.map((node) => node.center()).reduce((a, b) => a + b) /
        _nodes.length.toDouble();
    session.camera.centerOn(
      Node.closestTo(middle, _nodes).center(),
      Camera.defaultViewport,
    );
  }

  NodeId _randomId() {
    final random = Random();
    var id = NodeId.newId(1 + random.nextInt(0x7ffffffe));
    while (contains(id)) {
      id = NodeId.newId(1 + random.nextInt(0x7ffffffe));
    }
    return id;
  }

  NodeId _claimId(NodeId id) {
    if (id == noId) return generateId();
    if (contains(id)) {
      throw ArgumentError.value(id, 'id', 'Duplicate node id');
    }
    if (id.value >= nextId) _nextId = NodeId.newId(id.value + 1);
    return id;
  }

  /// Moves the members of each group with fewer than two members into its
  /// parent, one group at a time: dissolving an empty group can leave its
  /// parent too small.
  void _dissolveSmallGroups(void Function(Node node)? beforeRegroup) {
    while (true) {
      final counts = {for (final id in _groups.keys) id: 0};
      for (final parent in [
        for (final node in _nodes) node.groupId,
        for (final group in groups) group.groupId,
      ]) {
        if (parent != null) counts.update(parent, (count) => count + 1);
      }
      final small = counts.keys.firstWhereOrNull((id) => counts[id]! < 2);
      if (small == null) return;
      final parent = _groups.remove(small)!.groupId;
      for (final node in _nodes.where((node) => node.groupId == small)) {
        beforeRegroup?.call(node);
        node.groupId = parent;
      }
      for (final group in groups.where((group) => group.groupId == small)) {
        group.groupId = parent;
      }
    }
  }

  /// Detaches members of missing groups and breaks membership cycles, which
  /// only damaged files can contain.
  void _repairGroups() {
    groups.forEach(_repairAncestry);
    for (final node in _nodes) {
      if (!_groups.containsKey(node.groupId)) node.groupId = null;
    }
  }

  /// Detaches the first group above [group] whose parent is missing or
  /// closes a cycle.
  void _repairAncestry(Group group) {
    final seen = {group.id};
    for (var current = group; current.groupId != null;) {
      final parent = _groups[current.groupId];
      if (parent == null || !seen.add(parent.id)) {
        current.groupId = null;
        return;
      }
      current = parent;
    }
  }
}
