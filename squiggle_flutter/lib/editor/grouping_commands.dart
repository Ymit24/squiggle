import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/group.dart';
import 'package:squiggle_flutter/models/node_id.dart';
import 'package:squiggle_flutter/models/stack_layout.dart';

/// Whether the selection holds at least two units to group.
bool canGroupSelectedNodes(EditorContext context) =>
    ResolvedSelection.of(context).units.length >= 2;

List<Group> _selectedGroups(ResolvedSelection selection) =>
    selection.units.map(selection.document.groupById).nonNulls.toList();

bool canUngroupSelectedNodes(EditorContext context) =>
    _selectedGroups(ResolvedSelection.of(context)).isNotEmpty;

/// Groups the selected units inside the innermost group holding them all,
/// optionally with an auto [layout]. The new group sits where its top-most
/// member was.
void groupSelectedNodes(EditorContext context, {StackLayout? layout}) {
  final units = ResolvedSelection.of(context).units;
  if (units.length < 2) return;
  final parent = context.document.commonGroupOf(units);
  final label = layout == null ? 'Group Selected Nodes' : 'Add auto layout';

  late final Group group;
  context.history.run(label, (transaction) {
    group = transaction.addGroup(Group(groupId: parent, layout: layout));
    for (final id in units) {
      setGroupOf(context.document, transaction, id, group.id);
    }
  });
  context.selection
    ..enterGroup(parent)
    ..setSelection([group.id]);
}

/// Dissolves the selected groups into their parents; other units stay
/// selected alongside the former members.
void ungroupSelectedNodes(EditorContext context) {
  final selection = ResolvedSelection.of(context);
  final groups = _selectedGroups(selection);
  if (groups.isEmpty) return;
  final document = context.document;
  final newSelection = [
    for (final id in selection.units)
      ...switch (document.groupById(id)) {
        final group? => document.membersOf(group.id),
        null => [id],
      },
  ];

  context.history.run('Ungroup Selected Nodes', (transaction) {
    for (final group in groups) {
      for (final member in document.membersOf(group.id)) {
        setGroupOf(document, transaction, member, group.groupId);
      }
    }
  });
  context.selection.setSelection(newSelection);
}

/// Moves node or group [id] of [document] into [groupId] as part of
/// [transaction].
void setGroupOf(
  Document document,
  Transaction transaction,
  NodeId id,
  NodeId? groupId,
) {
  if (document.nodeById(id) case final node?) {
    transaction.update(node, (node) => node.groupId = groupId);
  } else {
    document.groupById(id)!.groupId = groupId;
  }
}
