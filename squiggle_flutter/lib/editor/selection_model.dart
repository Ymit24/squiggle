import 'package:flutter/foundation.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// Pure observable state of the current selection.
///
/// Ids name nodes or groups: a click on a group's member selects the group
/// unless the user has entered it. [enteredGroupId] is the group whose members
/// clicks select; null means the canvas root.
class SelectionModel extends ChangeNotifier {
  final List<NodeId> _selectedNodeIds = [];
  NodeId? _enteredGroupId;

  /// Selected node and group ids, top-most selection last.
  List<NodeId> get selectedNodeIds => List.unmodifiable(_selectedNodeIds);

  NodeId? get enteredGroupId => _enteredGroupId;

  bool get isEmpty => _selectedNodeIds.isEmpty;

  bool get isNotEmpty => _selectedNodeIds.isNotEmpty;

  void selectNode(NodeId nodeId) {
    _selectedNodeIds.remove(nodeId);
    _selectedNodeIds.add(nodeId);
    notifyListeners();
  }

  void deselectNode(NodeId nodeId) {
    if (_selectedNodeIds.remove(nodeId)) {
      notifyListeners();
    }
  }

  void clearSelection() {
    if (_selectedNodeIds.isEmpty) return;
    _selectedNodeIds.clear();
    notifyListeners();
  }

  void setSelection(Iterable<NodeId> ids) {
    _selectedNodeIds
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  /// Makes clicks select [groupId]'s members; null returns to the root.
  void enterGroup(NodeId? groupId) {
    if (_enteredGroupId == groupId) return;
    _enteredGroupId = groupId;
    notifyListeners();
  }

  bool isNodeSelected(NodeId nodeId) {
    return _selectedNodeIds.contains(nodeId);
  }
}
