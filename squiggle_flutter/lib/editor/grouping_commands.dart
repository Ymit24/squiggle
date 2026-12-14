import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/models/group.dart';

/// Whether the selection holds at least two units to group.
bool canGroupSelectedNodes(EditorContext context) =>
    ResolvedSelection.of(context).units.length >= 2;

List<Group> _selectedGroups(ResolvedSelection selection) =>
    selection.units.map(selection.document.groupById).nonNulls.toList();

bool canUngroupSelectedNodes(EditorContext context) =>
    _selectedGroups(ResolvedSelection.of(context)).isNotEmpty;

/// Groups the selected units inside the innermost group holding them all.
/// The new group sits where its top-most member was. Grouping every member
/// of a group leaves that group one member, so the new group replaces it.
void groupSelectedNodes(EditorContext context) {
  final units = ResolvedSelection.of(context).units;
  if (units.length < 2) return;
  final parent = context.document.commonGroupOf(units);

  late final Group group;
  context.history.run('Group Selected Nodes', (transaction) {
    group = transaction.addGroup(Group(groupId: parent));
    for (final id in units) {
      transaction.setGroup(id, group.id);
    }
  });
  context.selection
    ..enterGroup(group.groupId)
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
        transaction.setGroup(member, group.groupId);
      }
    }
  });
  context.selection.setSelection(newSelection);
}
