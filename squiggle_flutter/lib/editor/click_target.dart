import 'package:flutter/services.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/models/node_id.dart';

/// Whether Ctrl/Cmd is held, which makes clicks select nodes inside groups.
bool get isDeepSelectPressed =>
    HardwareKeyboard.instance.isControlPressed ||
    HardwareKeyboard.instance.isMetaPressed;

/// What a click on [node] selects, and the group it is selected within.
///
/// Clicks select the outermost unit inside the entered group. A node outside
/// the entered group is selected from the nearest group around both; a
/// [deep] click selects [node] itself.
({NodeId target, NodeId? scope}) clickTarget(
  EditorContext context,
  Node node, {
  bool deep = false,
}) {
  if (deep) return (target: node.id, scope: node.groupId);
  final document = context.document;
  var scope = context.selection.enteredGroupId;
  while (scope != null && !document.isWithin(node.id, scope)) {
    scope = document.groupIdOf(scope);
  }
  return (target: document.memberOf(node.id, scope)!, scope: scope);
}
