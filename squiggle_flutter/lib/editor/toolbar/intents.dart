import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/layer_order_commands.dart';

class ActivateBrushIntent extends Intent {
  const ActivateBrushIntent(this.index);

  final int index;
}

class ReorderSelectedNodesIntent extends Intent {
  const ReorderSelectedNodesIntent(this.action);

  final LayerOrder action;
}

class ActivateSelectToolIntent extends Intent {
  const ActivateSelectToolIntent();
}

class ActivatePanToolIntent extends Intent {
  const ActivatePanToolIntent();
}

class ToggleToolLockIntent extends Intent {
  const ToggleToolLockIntent();
}

class ActivateCreateRectToolIntent extends Intent {
  const ActivateCreateRectToolIntent();
}

class ActivateCreateCircleToolIntent extends Intent {
  const ActivateCreateCircleToolIntent();
}

class ActivateCreateLineToolIntent extends Intent {
  const ActivateCreateLineToolIntent();
}

class ActivateCreateTextToolIntent extends Intent {
  const ActivateCreateTextToolIntent();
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

class AddAutoLayoutIntent extends Intent {
  const AddAutoLayoutIntent();
}

class DuplicateSelectedFeaturesIntent extends Intent {
  const DuplicateSelectedFeaturesIntent();
}
