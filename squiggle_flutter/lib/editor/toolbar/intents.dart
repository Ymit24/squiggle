import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/layer_order_commands.dart';
import 'package:squiggle_flutter/editor/toolbar/tool_descriptor.dart';

class ActivateToolIntent extends Intent {
  const ActivateToolIntent(this.tool);

  final ToolDescriptor tool;
}

class ActivateBrushIntent extends Intent {
  const ActivateBrushIntent(this.index);

  final int index;
}

class ReorderSelectedNodesIntent extends Intent {
  const ReorderSelectedNodesIntent(this.action);

  final LayerOrder action;
}

class ToggleToolLockIntent extends Intent {
  const ToggleToolLockIntent();
}

class DeleteSelectedFeaturesIntent extends Intent {
  const DeleteSelectedFeaturesIntent();
}

class ClearSelectionIntent extends Intent {
  const ClearSelectionIntent();
}

class SelectAllIntent extends Intent {
  const SelectAllIntent();
}

class PasteImageIntent extends Intent {
  const PasteImageIntent();
}

class CopySelectedFeaturesIntent extends Intent {
  const CopySelectedFeaturesIntent();
}

class CutSelectedFeaturesIntent extends Intent {
  const CutSelectedFeaturesIntent();
}

class UndoDocumentIntent extends Intent {
  const UndoDocumentIntent();
}

class RedoDocumentIntent extends Intent {
  const RedoDocumentIntent();
}

class DuplicateSelectedFeaturesIntent extends Intent {
  const DuplicateSelectedFeaturesIntent();
}
